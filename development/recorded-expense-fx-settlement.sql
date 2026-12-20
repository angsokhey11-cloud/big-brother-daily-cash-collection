-- Historical snapshots remain unchanged. New snapshots retain the actual expense valuation.
alter table private.bb_salesman_expense_close_snapshots add column expense_exchange_rate numeric, add column expense_amount_usd numeric;

CREATE OR REPLACE FUNCTION public.bb_dcc_create_request(p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_ids text[];
  v_count integer;
  v_expected numeric:=0;
  v_actual_usd numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'actualCashUSD','')),'')::numeric,0),0);
  v_actual_khr numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'actualCashKHR','')),'')::numeric,0),0);
  v_closing_rate numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'closingRate','')),'')::numeric,0),0);
  v_actual_equiv numeric:=0;
  v_diff numeric:=0;
  v_method text:=trim(coalesce(p_payload->>'closeMethod','Hand Cash to Accountant'));
  v_bank text:=nullif(trim(coalesce(p_payload->>'bankAccount','')),'');
  v_tx text:=nullif(trim(coalesce(p_payload->>'transactionId','')),'');
  v_deposit_rate numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'depositRate','')),'')::numeric,0),0);
  v_bank_usd numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'bankDepositUSD','')),'')::numeric,0),0);
  v_expected_bank numeric:=0;
  v_bank_diff numeric:=0;
  v_close_id text;
  v_staff_id text;
  v_user_name text;
  v_sale_date date;
  v_location text;
  v_sales_staff text;
  v_sales_name text;
  v_note text:=nullif(trim(coalesce(p_payload->>'note','')),'');
  r record;
  v_customer_refund_ids text[]; v_customer_refund_count int:=0; v_customer_refund_usd numeric:=0; v_customer_refund_khr numeric:=0; v_customer_refund_equiv numeric:=0;
  v_expense_ids text[]; v_expense_count integer:=0; v_expense_usd numeric:=0; v_expense_khr numeric:=0; v_expense_equiv numeric:=0;
  v_gross_usd numeric:=0; v_gross_khr numeric:=0; v_existing_refund_usd numeric:=0; v_existing_refund_khr numeric:=0;
  v_refund_ids text[]; v_refund_total numeric:=0; v_refund_count integer:=0; v_gross_expected numeric:=0;
begin
  if not public.bb_has_module_access('daily_cash_collection','create') then
    raise exception 'Daily Cash Collection create access denied';
  end if;

  select array_agg(distinct trim(value))
  into v_ids
  from jsonb_array_elements_text(coalesce(p_payload->'invoiceIds','[]'::jsonb))
  where nullif(trim(value),'') is not null;

  if coalesce(array_length(v_ids,1),0)=0 then raise exception 'Select at least one Cash transaction'; end if;

  with cp as (
    select p.invoice_id,min(p.payment_date) cash_date
    from public.payments p
    where p.invoice_id=any(v_ids)
      and lower(trim(coalesce(p.payment_method,'')))='cash'
      and lower(trim(coalesce(p.payment_source,'')))='invoice'
      and coalesce(p.amount,0)>0
      and upper(coalesce(p.currency,'USD')) in ('USD','KHR')
    group by p.invoice_id
  )
  select count(*),min(cp.cash_date),min(coalesce(i.location_code,'')),
         min(coalesce(i.salesperson_staff_id,'')),min(coalesce(i.salesperson_name_snapshot,''))
  into v_count,v_sale_date,v_location,v_sales_staff,v_sales_name
  from cp
  join public.invoices i on i.invoice_id=cp.invoice_id;

  if v_count<>array_length(v_ids,1) then
    raise exception 'One or more selected records do not contain an initial Cash payment';
  end if;

  if exists(
    select 1
    from public.invoices i
    where i.invoice_id=any(v_ids)
      and not public.bb_has_location_access(coalesce(i.location_code,''))
  ) then
    raise exception 'One or more invoice locations are not allowed for this user';
  end if;

  if (select count(distinct coalesce(i.location_code,'')) from public.invoices i where i.invoice_id=any(v_ids))<>1
  or (select count(distinct coalesce(i.salesperson_staff_id,'')) from public.invoices i where i.invoice_id=any(v_ids))<>1 then
    raise exception 'Selected Cash transactions must have the same Location and Salesperson';
  end if;

  if exists(
    select 1
    from public.daily_cash_close_invoices ci
    join public.daily_cash_closes c on c.close_id=ci.close_id
    where ci.invoice_id=any(v_ids)
      and lower(coalesce(c.status,'')) not in ('rejected','cancelled','canceled')
  ) or exists(
    select 1
    from public.daily_cash_request_invoices ri
    join public.daily_cash_requests rq on rq.request_id=ri.request_id
    where ri.invoice_id=any(v_ids)
      and lower(coalesce(rq.status,'')) not in ('rejected','cancelled','canceled')
  ) then
    raise exception 'One or more selected Cash transactions are already pending or closed';
  end if;

  for r in
    with cp as (
      select
        p.invoice_id,
        upper(coalesce(max(nullif(trim(p.currency),'')),'USD')) cash_currency,
        max(coalesce(p.exchange_rate,0)) cash_exchange_rate,
        sum(coalesce(p.amount,0)) cash_amount
      from public.payments p
      where p.invoice_id=any(v_ids)
        and lower(trim(coalesce(p.payment_method,'')))='cash'
        and lower(trim(coalesce(p.payment_source,'')))='invoice'
        and coalesce(p.amount,0)>0
        and upper(coalesce(p.currency,'USD')) in ('USD','KHR')
      group by p.invoice_id
    )
    select i.invoice_id,i.invoice_no,cp.cash_currency,cp.cash_exchange_rate,cp.cash_amount
    from cp
    join public.invoices i on i.invoice_id=cp.invoice_id
    order by i.invoice_no
    for update of i
  loop
    if r.cash_currency='KHR' then
      if coalesce(r.cash_exchange_rate,0)<=0 then
        raise exception 'Cash transaction for invoice % is missing Exchange Rate',r.invoice_no;
      end if;
      v_expected:=v_expected+(r.cash_amount/r.cash_exchange_rate);
    else
      v_expected:=v_expected+r.cash_amount;
    end if;
  end loop;

  -- Recheck after locking the invoice rows: simultaneous cash close requests must not reuse them.
  if exists(select 1 from public.daily_cash_close_invoices ci join public.daily_cash_closes c on c.close_id=ci.close_id where ci.invoice_id=any(v_ids) and lower(coalesce(c.status,'')) not in ('rejected','cancelled','canceled'))
    or exists(select 1 from public.daily_cash_request_invoices ri join public.daily_cash_requests rq on rq.request_id=ri.request_id where ri.invoice_id=any(v_ids) and lower(coalesce(rq.status,'')) not in ('rejected','cancelled','canceled')) then
    raise exception 'One or more selected Cash transactions are already pending or closed';
  end if;
  v_gross_expected:=v_expected;
  SELECT array_agg(DISTINCT trim(value)) INTO v_refund_ids
  FROM jsonb_array_elements_text(coalesce(p_payload->'refundIds','[]'::jsonb))
  WHERE nullif(trim(value),'') IS NOT NULL;
  IF coalesce(array_length(v_refund_ids,1),0)>0 THEN
    PERFORM 1 FROM public.bb_salesman_refund_deductions d
    WHERE d.refund_id=ANY(v_refund_ids) ORDER BY d.refund_id FOR UPDATE;
    SELECT count(*),coalesce(sum(d.amount_usd),0) INTO v_refund_count,v_refund_total
    FROM public.bb_salesman_refund_deductions d
    WHERE d.refund_id=ANY(v_refund_ids) AND d.status='AVAILABLE'
      AND d.location_code=v_location AND d.salesman_staff_id=v_sales_staff;
    IF v_refund_count<>array_length(v_refund_ids,1) THEN
      RAISE EXCEPTION 'Refund is unavailable or assigned to a different salesman/location';
    END IF;
    IF v_refund_total>v_expected+0.000001 THEN
      RAISE EXCEPTION 'Refund deductions cannot exceed selected gross cash collection';
    END IF;
    v_expected:=v_gross_expected-v_refund_total;
  END IF;

  if jsonb_typeof(coalesce(p_payload->'expenseIds','[]'::jsonb))<>'array' then raise exception 'Expense IDs must be an array';end if;
  select array_agg(distinct btrim(value)) into v_expense_ids from jsonb_array_elements_text(coalesce(p_payload->'expenseIds','[]'::jsonb)) where btrim(value)<>'';
  if coalesce(cardinality(v_expense_ids),0)>0 then
    if cardinality(v_expense_ids)>150 or cardinality(v_expense_ids)<>jsonb_array_length(p_payload->'expenseIds') then raise exception 'Invalid or repeated expense deduction';end if;
    perform 1 from private.bb_salesman_expense_deductions d where d.expense_id=any(v_expense_ids) order by d.expense_id for update;
    select count(*),coalesce(sum(d.amount) filter(where d.currency='USD'),0),coalesce(sum(d.amount) filter(where d.currency='KHR'),0)
     ,coalesce(sum(e.amount_usd),0)
    into v_expense_count,v_expense_usd,v_expense_khr,v_expense_equiv
    from private.bb_salesman_expense_deductions d
    join public.expenses e on e.expense_id=d.expense_id
    where d.expense_id=any(v_expense_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location
      and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date
      and e.amount_usd>0 and (e.currency='USD' and e.amount_usd=e.amount or e.currency='KHR' and e.exchange_rate>0 and e.amount_usd=round(e.amount/nullif(e.exchange_rate,0),2));
    if v_expense_count<>cardinality(v_expense_ids) then raise exception 'Expense is unavailable or belongs to a different salesman/location';end if;
  end if;
  if jsonb_typeof(coalesce(p_payload->'customerRefundIds','[]'::jsonb))<>'array' then raise exception 'Customer refund IDs must be an array';end if;
  select array_agg(distinct btrim(value)) into v_customer_refund_ids from jsonb_array_elements_text(coalesce(p_payload->'customerRefundIds','[]'::jsonb)) where btrim(value)<>'';
  if coalesce(cardinality(v_customer_refund_ids),0)>0 then
    if cardinality(v_customer_refund_ids)>150 or cardinality(v_customer_refund_ids)<>jsonb_array_length(p_payload->'customerRefundIds') then raise exception 'Invalid or repeated customer refund';end if;
    perform 1 from private.bb_customer_balance_refunds d where d.refund_id=any(v_customer_refund_ids) order by d.refund_id for update;
    select count(*),coalesce(sum(d.amount) filter(where d.currency='USD'),0),coalesce(sum(d.amount) filter(where d.currency='KHR'),0)
    into v_customer_refund_count,v_customer_refund_usd,v_customer_refund_khr
    from private.bb_customer_balance_refunds d where d.refund_id=any(v_customer_refund_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location;
    if v_customer_refund_count<>cardinality(v_customer_refund_ids) then raise exception 'Customer refund is unavailable or belongs to a different salesman/location';end if;
    if exists(select 1 from private.bb_customer_balance_refunds d where d.refund_id=any(v_customer_refund_ids) and d.amount<>(select coalesce(sum(a.applied_bank_amount),0) from public.bb_bank_balance_allocations a where a.payment_source='REFUND' and a.payment_id=d.refund_id and a.reversed_at is null)) then raise exception 'Customer refund sources do not reconcile';end if;
  end if;
  if coalesce(cardinality(v_expense_ids),0)>0 or coalesce(cardinality(v_customer_refund_ids),0)>0 then
    select coalesce(sum(p.amount) filter(where upper(p.currency)='USD'),0),coalesce(sum(p.amount) filter(where upper(p.currency)='KHR'),0)
    into v_gross_usd,v_gross_khr from public.payments p where p.invoice_id=any(v_ids) and lower(trim(p.payment_method))='cash' and lower(trim(p.payment_source))='invoice' and p.amount>0;
    select coalesce(sum(rf.amount) filter(where rf.currency='USD'),0),coalesce(sum(rf.amount) filter(where rf.currency='KHR'),0)
    into v_existing_refund_usd,v_existing_refund_khr from public.bb_invoice_direct_refunds rf where rf.refund_id=any(v_refund_ids);
    if coalesce(cardinality(v_customer_refund_ids),0)>0 and (v_customer_refund_usd+v_existing_refund_usd>v_gross_usd or v_customer_refund_khr+v_existing_refund_khr>v_gross_khr) then raise exception 'Refund deductions cannot exceed selected sale cash in the same currency';end if;
    if v_customer_refund_khr>0 and v_closing_rate<=0 then raise exception 'Closing exchange rate required for KHR customer refunds';end if;
    v_customer_refund_equiv:=v_customer_refund_usd+case when v_customer_refund_khr>0 then v_customer_refund_khr/v_closing_rate else 0 end;
    if v_expense_equiv+v_customer_refund_equiv>v_expected+0.000001 then raise exception 'Deductions exceed remaining gross collection';end if;
    v_expected:=v_expected-v_expense_equiv-v_customer_refund_equiv;
  end if;
  if v_actual_khr>0 and v_closing_rate<=0 then raise exception 'Closing Exchange Rate is required'; end if;
  v_actual_equiv:=v_actual_usd+case when v_actual_khr>0 then v_actual_khr/v_closing_rate else 0 end;
  v_diff:=v_actual_equiv-v_expected;
  if abs(v_diff)>0.05 then raise exception 'Actual USD + KHR does not match selected Cash transaction value'; end if;

  if v_method not in ('Hand Cash to Accountant','Deposit to Company Bank') then raise exception 'Unsupported close method'; end if;
  if v_method='Deposit to Company Bank' then
    if v_bank is null or v_tx is null then raise exception 'Company Bank Account and Transaction ID are required'; end if;
    if exists(select 1 from public.daily_cash_closes where lower(trim(coalesce(bank_transaction_id,'')))=lower(v_tx)) then
      raise exception 'Transaction ID already exists';
    end if;
    if v_actual_khr>0 and v_deposit_rate<=0 then raise exception 'Deposit Exchange Rate is required'; end if;
    v_expected_bank:=v_actual_usd+case when v_actual_khr>0 then v_actual_khr/v_deposit_rate else 0 end;
    v_bank_diff:=v_bank_usd-v_expected_bank;
    if v_bank_usd<=0 or abs(v_bank_diff)>0.05 then
      raise exception 'Bank Deposit USD does not match collected cash at Deposit Exchange Rate';
    end if;
  end if;

  select au.staff_id,coalesce(s.staff_name,au.email)
  into v_staff_id,v_user_name
  from public.app_users au
  left join public.staff s on s.staff_id=au.staff_id
  where au.user_id=auth.uid() and au.active=true;

  v_close_id:=public.bb_next_prefixed_id('public.daily_cash_closes'::regclass,'close_id','DCC',6);

  insert into public.daily_cash_closes(
    close_id,close_date,requested_by_staff_id,requested_by_name_snapshot,requested_by_user_id,
    close_method,invoice_count,expected_usd,gross_expected_usd,salesman_refund_deduction_usd,actual_cash_usd,actual_cash_khr,closing_exchange_rate,
    actual_equivalent_usd,difference_usd,company_bank_account,bank_transaction_id,deposit_exchange_rate,
    bank_deposit_usd,expected_bank_usd,bank_difference_usd,status,note
  ) values (
    v_close_id,now(),v_staff_id,v_user_name,auth.uid(),
    v_method,v_count,v_expected,v_gross_expected,v_refund_total,v_actual_usd,v_actual_khr,v_closing_rate,
    v_actual_equiv,v_diff,case when v_method='Deposit to Company Bank' then v_bank else null end,
    case when v_method='Deposit to Company Bank' then v_tx else null end,
    case when v_method='Deposit to Company Bank' then v_deposit_rate else 0 end,
    case when v_method='Deposit to Company Bank' then v_bank_usd else 0 end,
    case when v_method='Deposit to Company Bank' then v_expected_bank else 0 end,
    case when v_method='Deposit to Company Bank' then v_bank_diff else 0 end,
    'Pending',v_note
  );

  insert into public.daily_cash_close_invoices(
    close_invoice_id,close_id,invoice_id,invoice_no_snapshot,invoice_date,customer_id,customer_name_snapshot,
    location_code,salesperson_staff_id,salesperson_name_snapshot,invoice_currency,invoice_exchange_rate,
    invoice_cash_amount,expected_usd
  )
  with cp as (
    select
      p.invoice_id,
      min(p.payment_date) cash_date,
      upper(coalesce(max(nullif(trim(p.currency),'')),'USD')) cash_currency,
      max(coalesce(p.exchange_rate,0)) cash_exchange_rate,
      sum(coalesce(p.amount,0)) cash_amount
    from public.payments p
    where p.invoice_id=any(v_ids)
      and lower(trim(coalesce(p.payment_method,'')))='cash'
      and lower(trim(coalesce(p.payment_source,'')))='invoice'
      and coalesce(p.amount,0)>0
      and upper(coalesce(p.currency,'USD')) in ('USD','KHR')
    group by p.invoice_id
  )
  select
    v_close_id||'-I'||lpad(row_number() over(order by i.invoice_no,i.invoice_id)::text,4,'0'),
    v_close_id,i.invoice_id,i.invoice_no,cp.cash_date,i.customer_id,i.customer_name_snapshot,
    i.location_code,i.salesperson_staff_id,i.salesperson_name_snapshot,cp.cash_currency,
    case when cp.cash_exchange_rate>0 then cp.cash_exchange_rate else i.exchange_rate end,
    cp.cash_amount,
    case when cp.cash_currency='KHR'
      then cp.cash_amount/nullif(case when cp.cash_exchange_rate>0 then cp.cash_exchange_rate else i.exchange_rate end,0)
      else cp.cash_amount
    end
  from cp
  join public.invoices i on i.invoice_id=cp.invoice_id;

  IF coalesce(array_length(v_refund_ids,1),0)>0 THEN
    UPDATE public.bb_salesman_refund_deductions d SET status='CLAIMED',close_id=v_close_id,updated_at=now()
    WHERE d.refund_id=ANY(v_refund_ids) AND d.status='AVAILABLE';
    IF (SELECT count(*) FROM public.bb_salesman_refund_deductions d WHERE d.close_id=v_close_id AND d.status='CLAIMED')<>array_length(v_refund_ids,1) THEN
      RAISE EXCEPTION 'Not all refund claims could be linked';
    END IF;
  END IF;

  if coalesce(cardinality(v_expense_ids),0)>0 then
    update private.bb_salesman_expense_deductions set status='CLAIMED',close_id=v_close_id,updated_at=now()
      where expense_id=any(v_expense_ids) and status='AVAILABLE';
    if (select count(*) from private.bb_salesman_expense_deductions where close_id=v_close_id and status='CLAIMED')<>cardinality(v_expense_ids) then raise exception 'Expense claim failed';end if;
    insert into private.bb_salesman_expense_close_snapshots(close_id,expense_id,description,expense_date,currency,amount,expense_exchange_rate,expense_amount_usd)
    select v_close_id,d.expense_id,d.description,d.expense_date,d.currency,d.amount,e.exchange_rate,e.amount_usd from private.bb_salesman_expense_deductions d join public.expenses e on e.expense_id=d.expense_id where d.close_id=v_close_id and d.status='CLAIMED';
    update public.daily_cash_closes set salesman_expense_deduction_usd=v_expense_equiv,salesman_expense_cash_usd=v_expense_usd,salesman_expense_cash_khr=v_expense_khr where close_id=v_close_id;
  end if;
  if coalesce(cardinality(v_customer_refund_ids),0)>0 then
    update private.bb_customer_balance_refunds set status='CLAIMED',close_id=v_close_id,updated_at=now()
      where refund_id=any(v_customer_refund_ids) and status='AVAILABLE';
    if (select count(*) from private.bb_customer_balance_refunds where close_id=v_close_id and status='CLAIMED')<>cardinality(v_customer_refund_ids) then raise exception 'Customer refund claim failed';end if;
    insert into private.bb_customer_balance_refund_close_snapshots(close_id,refund_id,customer_name,refund_date,currency,amount,sources)
    select v_close_id,d.refund_id,d.customer_name,d.refund_date,d.currency,d.amount,
      (select coalesce(jsonb_agg(jsonb_build_object('transactionId',a.transaction_id,'amount',a.applied_bank_amount) order by a.transaction_id),'[]'::jsonb) from public.bb_bank_balance_allocations a where a.payment_id=d.refund_id and a.payment_source='REFUND' and a.reversed_at is null)
    from private.bb_customer_balance_refunds d where d.close_id=v_close_id and d.status='CLAIMED';
    update public.daily_cash_closes set customer_balance_refund_usd=v_customer_refund_equiv,customer_balance_refund_cash_usd=v_customer_refund_usd,customer_balance_refund_cash_khr=v_customer_refund_khr where close_id=v_close_id;
  end if;
  return jsonb_build_object(
    'customerRefundUSD',v_customer_refund_equiv,'customerRefundCashUSD',v_customer_refund_usd,'customerRefundCashKHR',v_customer_refund_khr,
    'expenseDeductionUSD',v_expense_equiv,'expenseCashUSD',v_expense_usd,'expenseCashKHR',v_expense_khr,
    'success',true,
    'closeId',v_close_id,
    'requestId',v_close_id,
    'invoiceCount',v_count,
    'expectedUSD',v_expected,
    'grossExpectedUSD',v_gross_expected,
    'salesmanRefundUSD',v_refund_total,
    'actualEquivalentUSD',v_actual_equiv,
    'differenceUSD',v_diff,
    'status','Pending'
  );
end;
$function$
;

CREATE OR REPLACE FUNCTION public.bb_dcc_mobile_create_request(p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_ids text[];
  v_count integer;
  v_expected numeric:=0;
  v_actual_usd numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'actualCashUSD','')),'')::numeric,0),0);
  v_actual_khr numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'actualCashKHR','')),'')::numeric,0),0);
  v_closing_rate numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'closingRate','')),'')::numeric,0),0);
  v_actual_equiv numeric:=0;
  v_diff numeric:=0;
  v_method text:=trim(coalesce(p_payload->>'closeMethod','Hand Cash to Accountant'));
  v_bank text:=nullif(trim(coalesce(p_payload->>'bankAccount','')),'');
  v_tx text:=nullif(trim(coalesce(p_payload->>'transactionId','')),'');
  v_deposit_rate numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'depositRate','')),'')::numeric,0),0);
  v_bank_usd numeric:=greatest(coalesce(nullif(trim(coalesce(p_payload->>'bankDepositUSD','')),'')::numeric,0),0);
  v_expected_bank numeric:=0;
  v_bank_diff numeric:=0;
  v_close_id text;
  v_staff_id text;
  v_user_name text;
  v_sale_date date;
  v_location text;
  v_sales_staff text;
  v_sales_name text;
  v_note text:=nullif(trim(coalesce(p_payload->>'note','')),'');
  r record;
  v_customer_refund_ids text[]; v_customer_refund_count int:=0; v_customer_refund_usd numeric:=0; v_customer_refund_khr numeric:=0; v_customer_refund_equiv numeric:=0;
  v_expense_ids text[]; v_expense_count integer:=0; v_expense_usd numeric:=0; v_expense_khr numeric:=0; v_expense_equiv numeric:=0;
  v_gross_usd numeric:=0; v_gross_khr numeric:=0; v_existing_refund_usd numeric:=0; v_existing_refund_khr numeric:=0;
  v_refund_ids text[]; v_refund_total numeric:=0; v_refund_count integer:=0; v_gross_expected numeric:=0;
begin
  if auth.uid() is null or not public.bb_is_active_user() or not public.bb_dcc_mobile_has_access('create') then
    raise exception 'Daily Cash Collection create access denied';
  end if;

  select array_agg(distinct trim(value))
  into v_ids
  from jsonb_array_elements_text(coalesce(p_payload->'invoiceIds','[]'::jsonb))
  where nullif(trim(value),'') is not null;

  if coalesce(array_length(v_ids,1),0)=0 then raise exception 'Select at least one Cash transaction'; end if;

  with cp as (
    select p.invoice_id,min(p.payment_date) cash_date
    from public.payments p
    where p.invoice_id=any(v_ids)
      and lower(trim(coalesce(p.payment_method,'')))='cash'
      and lower(trim(coalesce(p.payment_source,'')))='invoice'
      and coalesce(p.amount,0)>0
      and upper(coalesce(p.currency,'USD')) in ('USD','KHR')
    group by p.invoice_id
  )
  select count(*),min(cp.cash_date),min(coalesce(i.location_code,'')),
         min(coalesce(i.salesperson_staff_id,'')),min(coalesce(i.salesperson_name_snapshot,''))
  into v_count,v_sale_date,v_location,v_sales_staff,v_sales_name
  from cp
  join public.invoices i on i.invoice_id=cp.invoice_id;

  if v_count<>array_length(v_ids,1) then
    raise exception 'One or more selected records do not contain an initial Cash payment';
  end if;

  -- Preserve mobile's existing all-location, paid Cash invoice scope.
  if exists(select 1 from public.invoices i where i.invoice_id=any(v_ids) and
    (lower(trim(coalesce(i.payment_method,'')))<>'cash' or coalesce(i.amount_paid,0)<=0 or upper(coalesce(i.currency,'USD')) not in ('USD','KHR'))) then raise exception 'Mobile Daily Cash can contain only paid Cash invoices'; end if;

  if (select count(distinct coalesce(i.location_code,'')) from public.invoices i where i.invoice_id=any(v_ids))<>1
  or (select count(distinct coalesce(i.salesperson_staff_id,'')) from public.invoices i where i.invoice_id=any(v_ids))<>1 then
    raise exception 'Selected Cash transactions must have the same Location and Salesperson';
  end if;

  if exists(
    select 1
    from public.daily_cash_close_invoices ci
    join public.daily_cash_closes c on c.close_id=ci.close_id
    where ci.invoice_id=any(v_ids)
      and lower(coalesce(c.status,'')) not in ('rejected','cancelled','canceled')
  ) or exists(
    select 1
    from public.daily_cash_request_invoices ri
    join public.daily_cash_requests rq on rq.request_id=ri.request_id
    where ri.invoice_id=any(v_ids)
      and lower(coalesce(rq.status,'')) not in ('rejected','cancelled','canceled')
  ) then
    raise exception 'One or more selected Cash transactions are already pending or closed';
  end if;

  for r in
    with cp as (
      select
        p.invoice_id,
        upper(coalesce(max(nullif(trim(p.currency),'')),'USD')) cash_currency,
        max(coalesce(p.exchange_rate,0)) cash_exchange_rate,
        sum(coalesce(p.amount,0)) cash_amount
      from public.payments p
      where p.invoice_id=any(v_ids)
        and lower(trim(coalesce(p.payment_method,'')))='cash'
        and lower(trim(coalesce(p.payment_source,'')))='invoice'
        and coalesce(p.amount,0)>0
        and upper(coalesce(p.currency,'USD')) in ('USD','KHR')
      group by p.invoice_id
    )
    select i.invoice_id,i.invoice_no,cp.cash_currency,cp.cash_exchange_rate,cp.cash_amount
    from cp
    join public.invoices i on i.invoice_id=cp.invoice_id
    order by i.invoice_no
    for update of i
  loop
    if r.cash_currency='KHR' then
      if coalesce(r.cash_exchange_rate,0)<=0 then
        raise exception 'Cash transaction for invoice % is missing Exchange Rate',r.invoice_no;
      end if;
      v_expected:=v_expected+(r.cash_amount/r.cash_exchange_rate);
    else
      v_expected:=v_expected+r.cash_amount;
    end if;
  end loop;

  -- Recheck after locking the invoice rows: simultaneous cash close requests must not reuse them.
  if exists(select 1 from public.daily_cash_close_invoices ci join public.daily_cash_closes c on c.close_id=ci.close_id where ci.invoice_id=any(v_ids) and lower(coalesce(c.status,'')) not in ('rejected','cancelled','canceled'))
    or exists(select 1 from public.daily_cash_request_invoices ri join public.daily_cash_requests rq on rq.request_id=ri.request_id where ri.invoice_id=any(v_ids) and lower(coalesce(rq.status,'')) not in ('rejected','cancelled','canceled')) then
    raise exception 'One or more selected Cash transactions are already pending or closed';
  end if;
  v_gross_expected:=v_expected;
  SELECT array_agg(DISTINCT trim(value)) INTO v_refund_ids
  FROM jsonb_array_elements_text(coalesce(p_payload->'refundIds','[]'::jsonb))
  WHERE nullif(trim(value),'') IS NOT NULL;
  IF coalesce(array_length(v_refund_ids,1),0)>0 THEN
    PERFORM 1 FROM public.bb_salesman_refund_deductions d
    WHERE d.refund_id=ANY(v_refund_ids) ORDER BY d.refund_id FOR UPDATE;
    SELECT count(*),coalesce(sum(d.amount_usd),0) INTO v_refund_count,v_refund_total
    FROM public.bb_salesman_refund_deductions d
    WHERE d.refund_id=ANY(v_refund_ids) AND d.status='AVAILABLE'
      AND d.location_code=v_location AND d.salesman_staff_id=v_sales_staff;
    IF v_refund_count<>array_length(v_refund_ids,1) THEN
      RAISE EXCEPTION 'Refund is unavailable or assigned to a different salesman/location';
    END IF;
    IF v_refund_total>v_expected+0.000001 THEN
      RAISE EXCEPTION 'Refund deductions cannot exceed selected gross cash collection';
    END IF;
    v_expected:=v_gross_expected-v_refund_total;
  END IF;

  if jsonb_typeof(coalesce(p_payload->'expenseIds','[]'::jsonb))<>'array' then raise exception 'Expense IDs must be an array';end if;
  select array_agg(distinct btrim(value)) into v_expense_ids from jsonb_array_elements_text(coalesce(p_payload->'expenseIds','[]'::jsonb)) where btrim(value)<>'';
  if coalesce(cardinality(v_expense_ids),0)>0 then
    if cardinality(v_expense_ids)>150 or cardinality(v_expense_ids)<>jsonb_array_length(p_payload->'expenseIds') then raise exception 'Invalid or repeated expense deduction';end if;
    perform 1 from private.bb_salesman_expense_deductions d where d.expense_id=any(v_expense_ids) order by d.expense_id for update;
    select count(*),coalesce(sum(d.amount) filter(where d.currency='USD'),0),coalesce(sum(d.amount) filter(where d.currency='KHR'),0)
     ,coalesce(sum(e.amount_usd),0)
    into v_expense_count,v_expense_usd,v_expense_khr,v_expense_equiv
    from private.bb_salesman_expense_deductions d
    join public.expenses e on e.expense_id=d.expense_id
    where d.expense_id=any(v_expense_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location
      and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date
      and e.amount_usd>0 and (e.currency='USD' and e.amount_usd=e.amount or e.currency='KHR' and e.exchange_rate>0 and e.amount_usd=round(e.amount/nullif(e.exchange_rate,0),2));
    if v_expense_count<>cardinality(v_expense_ids) then raise exception 'Expense is unavailable or belongs to a different salesman/location';end if;
  end if;
  if jsonb_typeof(coalesce(p_payload->'customerRefundIds','[]'::jsonb))<>'array' then raise exception 'Customer refund IDs must be an array';end if;
  select array_agg(distinct btrim(value)) into v_customer_refund_ids from jsonb_array_elements_text(coalesce(p_payload->'customerRefundIds','[]'::jsonb)) where btrim(value)<>'';
  if coalesce(cardinality(v_customer_refund_ids),0)>0 then
    if cardinality(v_customer_refund_ids)>150 or cardinality(v_customer_refund_ids)<>jsonb_array_length(p_payload->'customerRefundIds') then raise exception 'Invalid or repeated customer refund';end if;
    perform 1 from private.bb_customer_balance_refunds d where d.refund_id=any(v_customer_refund_ids) order by d.refund_id for update;
    select count(*),coalesce(sum(d.amount) filter(where d.currency='USD'),0),coalesce(sum(d.amount) filter(where d.currency='KHR'),0)
    into v_customer_refund_count,v_customer_refund_usd,v_customer_refund_khr
    from private.bb_customer_balance_refunds d where d.refund_id=any(v_customer_refund_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location;
    if v_customer_refund_count<>cardinality(v_customer_refund_ids) then raise exception 'Customer refund is unavailable or belongs to a different salesman/location';end if;
    if exists(select 1 from private.bb_customer_balance_refunds d where d.refund_id=any(v_customer_refund_ids) and d.amount<>(select coalesce(sum(a.applied_bank_amount),0) from public.bb_bank_balance_allocations a where a.payment_source='REFUND' and a.payment_id=d.refund_id and a.reversed_at is null)) then raise exception 'Customer refund sources do not reconcile';end if;
  end if;
  if coalesce(cardinality(v_expense_ids),0)>0 or coalesce(cardinality(v_customer_refund_ids),0)>0 then
    select coalesce(sum(p.amount) filter(where upper(p.currency)='USD'),0),coalesce(sum(p.amount) filter(where upper(p.currency)='KHR'),0)
    into v_gross_usd,v_gross_khr from public.payments p where p.invoice_id=any(v_ids) and lower(trim(p.payment_method))='cash' and lower(trim(p.payment_source))='invoice' and p.amount>0;
    select coalesce(sum(rf.amount) filter(where rf.currency='USD'),0),coalesce(sum(rf.amount) filter(where rf.currency='KHR'),0)
    into v_existing_refund_usd,v_existing_refund_khr from public.bb_invoice_direct_refunds rf where rf.refund_id=any(v_refund_ids);
    if coalesce(cardinality(v_customer_refund_ids),0)>0 and (v_customer_refund_usd+v_existing_refund_usd>v_gross_usd or v_customer_refund_khr+v_existing_refund_khr>v_gross_khr) then raise exception 'Refund deductions cannot exceed selected sale cash in the same currency';end if;
    if v_customer_refund_khr>0 and v_closing_rate<=0 then raise exception 'Closing exchange rate required for KHR customer refunds';end if;
    v_customer_refund_equiv:=v_customer_refund_usd+case when v_customer_refund_khr>0 then v_customer_refund_khr/v_closing_rate else 0 end;
    if v_expense_equiv+v_customer_refund_equiv>v_expected+0.000001 then raise exception 'Deductions exceed remaining gross collection';end if;
    v_expected:=v_expected-v_expense_equiv-v_customer_refund_equiv;
  end if;
  if v_actual_khr>0 and v_closing_rate<=0 then raise exception 'Closing Exchange Rate is required'; end if;
  v_actual_equiv:=v_actual_usd+case when v_actual_khr>0 then v_actual_khr/v_closing_rate else 0 end;
  v_diff:=v_actual_equiv-v_expected;
  if abs(v_diff)>0.05 then raise exception 'Actual USD + KHR does not match selected Cash transaction value'; end if;

  if v_method not in ('Hand Cash to Accountant','Deposit to Company Bank') then raise exception 'Unsupported close method'; end if;
  if v_method='Deposit to Company Bank' then
    if v_bank is null or v_tx is null then raise exception 'Company Bank Account and Transaction ID are required'; end if;
    if exists(select 1 from public.daily_cash_closes where lower(trim(coalesce(bank_transaction_id,'')))=lower(v_tx)) then
      raise exception 'Transaction ID already exists';
    end if;
    if v_actual_khr>0 and v_deposit_rate<=0 then raise exception 'Deposit Exchange Rate is required'; end if;
    v_expected_bank:=v_actual_usd+case when v_actual_khr>0 then v_actual_khr/v_deposit_rate else 0 end;
    v_bank_diff:=v_bank_usd-v_expected_bank;
    if v_bank_usd<=0 or abs(v_bank_diff)>0.05 then
      raise exception 'Bank Deposit USD does not match collected cash at Deposit Exchange Rate';
    end if;
  end if;

  select au.staff_id,coalesce(s.staff_name,au.email)
  into v_staff_id,v_user_name
  from public.app_users au
  left join public.staff s on s.staff_id=au.staff_id
  where au.user_id=auth.uid() and au.active=true;

  v_close_id:=public.bb_next_prefixed_id('public.daily_cash_closes'::regclass,'close_id','DCC',6);

  insert into public.daily_cash_closes(
    close_id,close_date,requested_by_staff_id,requested_by_name_snapshot,requested_by_user_id,
    close_method,invoice_count,expected_usd,gross_expected_usd,salesman_refund_deduction_usd,actual_cash_usd,actual_cash_khr,closing_exchange_rate,
    actual_equivalent_usd,difference_usd,company_bank_account,bank_transaction_id,deposit_exchange_rate,
    bank_deposit_usd,expected_bank_usd,bank_difference_usd,status,note
  ) values (
    v_close_id,now(),v_staff_id,v_user_name,auth.uid(),
    v_method,v_count,v_expected,v_gross_expected,v_refund_total,v_actual_usd,v_actual_khr,v_closing_rate,
    v_actual_equiv,v_diff,case when v_method='Deposit to Company Bank' then v_bank else null end,
    case when v_method='Deposit to Company Bank' then v_tx else null end,
    case when v_method='Deposit to Company Bank' then v_deposit_rate else 0 end,
    case when v_method='Deposit to Company Bank' then v_bank_usd else 0 end,
    case when v_method='Deposit to Company Bank' then v_expected_bank else 0 end,
    case when v_method='Deposit to Company Bank' then v_bank_diff else 0 end,
    'Pending',v_note
  );

  insert into public.daily_cash_close_invoices(
    close_invoice_id,close_id,invoice_id,invoice_no_snapshot,invoice_date,customer_id,customer_name_snapshot,
    location_code,salesperson_staff_id,salesperson_name_snapshot,invoice_currency,invoice_exchange_rate,
    invoice_cash_amount,expected_usd
  )
  with cp as (
    select
      p.invoice_id,
      min(p.payment_date) cash_date,
      upper(coalesce(max(nullif(trim(p.currency),'')),'USD')) cash_currency,
      max(coalesce(p.exchange_rate,0)) cash_exchange_rate,
      sum(coalesce(p.amount,0)) cash_amount
    from public.payments p
    where p.invoice_id=any(v_ids)
      and lower(trim(coalesce(p.payment_method,'')))='cash'
      and lower(trim(coalesce(p.payment_source,'')))='invoice'
      and coalesce(p.amount,0)>0
      and upper(coalesce(p.currency,'USD')) in ('USD','KHR')
    group by p.invoice_id
  )
  select
    v_close_id||'-I'||lpad(row_number() over(order by i.invoice_no,i.invoice_id)::text,4,'0'),
    v_close_id,i.invoice_id,i.invoice_no,cp.cash_date,i.customer_id,i.customer_name_snapshot,
    i.location_code,i.salesperson_staff_id,i.salesperson_name_snapshot,cp.cash_currency,
    case when cp.cash_exchange_rate>0 then cp.cash_exchange_rate else i.exchange_rate end,
    cp.cash_amount,
    case when cp.cash_currency='KHR'
      then cp.cash_amount/nullif(case when cp.cash_exchange_rate>0 then cp.cash_exchange_rate else i.exchange_rate end,0)
      else cp.cash_amount
    end
  from cp
  join public.invoices i on i.invoice_id=cp.invoice_id;

  IF coalesce(array_length(v_refund_ids,1),0)>0 THEN
    UPDATE public.bb_salesman_refund_deductions d SET status='CLAIMED',close_id=v_close_id,updated_at=now()
    WHERE d.refund_id=ANY(v_refund_ids) AND d.status='AVAILABLE';
    IF (SELECT count(*) FROM public.bb_salesman_refund_deductions d WHERE d.close_id=v_close_id AND d.status='CLAIMED')<>array_length(v_refund_ids,1) THEN
      RAISE EXCEPTION 'Not all refund claims could be linked';
    END IF;
  END IF;

  if coalesce(cardinality(v_expense_ids),0)>0 then
    update private.bb_salesman_expense_deductions set status='CLAIMED',close_id=v_close_id,updated_at=now()
      where expense_id=any(v_expense_ids) and status='AVAILABLE';
    if (select count(*) from private.bb_salesman_expense_deductions where close_id=v_close_id and status='CLAIMED')<>cardinality(v_expense_ids) then raise exception 'Expense claim failed';end if;
    insert into private.bb_salesman_expense_close_snapshots(close_id,expense_id,description,expense_date,currency,amount,expense_exchange_rate,expense_amount_usd)
    select v_close_id,d.expense_id,d.description,d.expense_date,d.currency,d.amount,e.exchange_rate,e.amount_usd from private.bb_salesman_expense_deductions d join public.expenses e on e.expense_id=d.expense_id where d.close_id=v_close_id and d.status='CLAIMED';
    update public.daily_cash_closes set salesman_expense_deduction_usd=v_expense_equiv,salesman_expense_cash_usd=v_expense_usd,salesman_expense_cash_khr=v_expense_khr where close_id=v_close_id;
  end if;
  if coalesce(cardinality(v_customer_refund_ids),0)>0 then
    update private.bb_customer_balance_refunds set status='CLAIMED',close_id=v_close_id,updated_at=now()
      where refund_id=any(v_customer_refund_ids) and status='AVAILABLE';
    if (select count(*) from private.bb_customer_balance_refunds where close_id=v_close_id and status='CLAIMED')<>cardinality(v_customer_refund_ids) then raise exception 'Customer refund claim failed';end if;
    insert into private.bb_customer_balance_refund_close_snapshots(close_id,refund_id,customer_name,refund_date,currency,amount,sources)
    select v_close_id,d.refund_id,d.customer_name,d.refund_date,d.currency,d.amount,
      (select coalesce(jsonb_agg(jsonb_build_object('transactionId',a.transaction_id,'amount',a.applied_bank_amount) order by a.transaction_id),'[]'::jsonb) from public.bb_bank_balance_allocations a where a.payment_id=d.refund_id and a.payment_source='REFUND' and a.reversed_at is null)
    from private.bb_customer_balance_refunds d where d.close_id=v_close_id and d.status='CLAIMED';
    update public.daily_cash_closes set customer_balance_refund_usd=v_customer_refund_equiv,customer_balance_refund_cash_usd=v_customer_refund_usd,customer_balance_refund_cash_khr=v_customer_refund_khr where close_id=v_close_id;
  end if;
  return jsonb_build_object(
    'customerRefundUSD',v_customer_refund_equiv,'customerRefundCashUSD',v_customer_refund_usd,'customerRefundCashKHR',v_customer_refund_khr,
    'expenseDeductionUSD',v_expense_equiv,'expenseCashUSD',v_expense_usd,'expenseCashKHR',v_expense_khr,
    'success',true,
    'closeId',v_close_id,
    'requestId',v_close_id,
    'invoiceCount',v_count,
    'expectedUSD',v_expected,
    'grossExpectedUSD',v_gross_expected,
    'salesmanRefundUSD',v_refund_total,
    'actualEquivalentUSD',v_actual_equiv,
    'differenceUSD',v_diff,
    'status','Pending'
  );
end;
$function$
;

CREATE OR REPLACE FUNCTION public.bb_salesman_expense_available_v1(p_salesman text, p_location text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','create') or not public.bb_has_location_access(p_location) then raise exception 'Collection access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount,'exchangeRate',e.exchange_rate,'amountUSD',e.amount_usd) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_deductions d join public.expenses e on e.expense_id=d.expense_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date),'[]'::jsonb);
end;$function$
;

CREATE OR REPLACE FUNCTION public.bb_salesman_expense_close_details_v1(p_close_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not ((public.bb_has_module_access('daily_cash_collection','view') or public.bb_dcc_mobile_has_access('view')) or public.bb_has_module_access('admin_work','approve')) or not exists(select 1 from public.daily_cash_closes c where c.close_id=p_close_id and (c.requested_by_user_id=auth.uid() or public.bb_is_admin())) then raise exception 'Receipt access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount,'exchangeRate',d.expense_exchange_rate,'amountUSD',d.expense_amount_usd,'status',c.status) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_close_snapshots d join public.daily_cash_closes c on c.close_id=d.close_id where d.close_id=p_close_id),'[]'::jsonb);
end;$function$
;

CREATE OR REPLACE FUNCTION public.bb_salesman_mobile_deductions_available_v1(p_salesman text, p_location text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_dcc_mobile_has_access('create') then raise exception 'Mobile Cash Collection create access denied';end if;
 if not exists(select 1 from public.invoices i where i.salesperson_staff_id=p_salesman and i.location_code=p_location and lower(trim(coalesce(i.payment_method,'')))='cash' and i.amount_paid>0) then raise exception 'No eligible salesman cash location';end if;
 return jsonb_build_object(
 'invoiceRefunds',coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'invoiceNo',i.invoice_no,'amountUSD',d.amount_usd) order by d.created_at,d.refund_id) from public.bb_salesman_refund_deductions d join public.invoices i on i.invoice_id=d.invoice_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb),
 'expenses',coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount,'exchangeRate',e.exchange_rate,'amountUSD',e.amount_usd) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_deductions d join public.expenses e on e.expense_id=d.expense_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date),'[]'::jsonb),
 'customerRefunds',coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refunds d where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb));
end;$function$
;
