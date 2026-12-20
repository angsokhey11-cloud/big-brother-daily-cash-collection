-- RELEASE CANDIDATE: NOT DEPLOYED. Requires verified recovery point and authorized release.
-- Baseline captured 2026-12-19 from BIG BROTHER live. Do not merge reconstructed test branch.
begin;
set local lock_timeout='5s';
do $release_preflight$
begin
  if to_regclass('private.bb_ar_consolidated_request_sources') is not null then raise exception 'Already installed or partial migration: bb_ar_consolidated_request_sources'; end if;
  if to_regclass('private.bb_customer_balance_group_sources') is not null then raise exception 'Already installed or partial migration: bb_customer_balance_group_sources'; end if;
  if to_regclass('private.bb_customer_balance_groups') is not null then raise exception 'Already installed or partial migration: bb_customer_balance_groups'; end if;
  if to_regclass('private.bb_customer_balance_refund_close_snapshots') is not null then raise exception 'Already installed or partial migration: bb_customer_balance_refund_close_snapshots'; end if;
  if to_regclass('private.bb_customer_balance_refund_reversals') is not null then raise exception 'Already installed or partial migration: bb_customer_balance_refund_reversals'; end if;
  if to_regclass('private.bb_customer_balance_refunds') is not null then raise exception 'Already installed or partial migration: bb_customer_balance_refunds'; end if;
  if to_regclass('private.bb_salesman_expense_close_snapshots') is not null then raise exception 'Already installed or partial migration: bb_salesman_expense_close_snapshots'; end if;
  if to_regclass('private.bb_salesman_expense_deductions') is not null then raise exception 'Already installed or partial migration: bb_salesman_expense_deductions'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='private.bb_bank_guard_payment' and pg_get_function_identity_arguments(p.oid)='' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='6aecb8b7801ac6a65474296b4c4dd4e1') then raise exception 'Production baseline changed: private.bb_bank_guard_payment; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='private.bb_wallet_close_small_remainder_v1' and pg_get_function_identity_arguments(p.oid)='p_tid text, p_reason text' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='63bacc8308c54a56d5792aa1ab1eca56') then raise exception 'Production baseline changed: private.bb_wallet_close_small_remainder_v1; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='private.bb_wallet_round_after_allocation_v1' and pg_get_function_identity_arguments(p.oid)='' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='5e9223d1550000e2bbb742b7edf459a0') then raise exception 'Production baseline changed: private.bb_wallet_round_after_allocation_v1; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_admin_pending_daily_cash' and pg_get_function_identity_arguments(p.oid)='' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='c353a5f1031b0258b2ddc4f28b2e69f4') then raise exception 'Production baseline changed: public.bb_admin_pending_daily_cash; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_ar_bank_assistant_clear_v1' and pg_get_function_identity_arguments(p.oid)='p_payload jsonb' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='ea7a9b9baa5f65c1f97d91ad272351a7') then raise exception 'Production baseline changed: public.bb_ar_bank_assistant_clear_v1; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_ar_bank_assistant_list_v1' and pg_get_function_identity_arguments(p.oid)='' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='c5b39de53fe4f5ed25ad811eac8f99f0') then raise exception 'Production baseline changed: public.bb_ar_bank_assistant_list_v1; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_ar_bank_assistant_submit_v1' and pg_get_function_identity_arguments(p.oid)='p_payload jsonb' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='1a16351d58399b5de25bdaf1837b5166') then raise exception 'Production baseline changed: public.bb_ar_bank_assistant_submit_v1; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_ar_request_detail' and pg_get_function_identity_arguments(p.oid)='p_request_id text' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='1a32edbbbcd471274ef89441100f49d3') then raise exception 'Production baseline changed: public.bb_ar_request_detail; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_dcc_closing_receipts_v1' and pg_get_function_identity_arguments(p.oid)='p_receipt_id text, p_query text, p_offset integer' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='5536a9b22c05ec02b0f448dcc403b3b9') then raise exception 'Production baseline changed: public.bb_dcc_closing_receipts_v1; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_dcc_combined_receipt_submit_v2' and pg_get_function_identity_arguments(p.oid)='p_payload jsonb' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='c1fcc9c9d97a38f5d4f1998a3303fda9') then raise exception 'Production baseline changed: public.bb_dcc_combined_receipt_submit_v2; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_dcc_create_request' and pg_get_function_identity_arguments(p.oid)='p_payload jsonb' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='258377ad1ca9ca8de5fdcb4fc50ca5e7') then raise exception 'Production baseline changed: public.bb_dcc_create_request; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_dcc_mobile_create_request' and pg_get_function_identity_arguments(p.oid)='p_payload jsonb' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='68dbfe3a0244c2b1d5b9bbda4ab33c96') then raise exception 'Production baseline changed: public.bb_dcc_mobile_create_request; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_dcc_mobile_invoice_list' and pg_get_function_identity_arguments(p.oid)='' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='cc724c05eff12fd249722140862ee80d') then raise exception 'Production baseline changed: public.bb_dcc_mobile_invoice_list; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_expense_create' and pg_get_function_identity_arguments(p.oid)='p_payload jsonb' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='b65e0226fa282d499c5af9f1d2b77e3b') then raise exception 'Production baseline changed: public.bb_expense_create; review and regenerate release'; end if;
  if not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname||'.'||p.proname='public.bb_salesman_refund_close_status_v1' and pg_get_function_identity_arguments(p.oid)='' and (case when p.prokind='f' then md5(pg_get_functiondef(p.oid)) else null end)='ca499d323884f930507d211aee22bc02') then raise exception 'Production baseline changed: public.bb_salesman_refund_close_status_v1; review and regenerate release'; end if;
end
$release_preflight$;

-- Source: development/salesman-cash-deductions-candidate.sql
-- Development candidate: expense-funded salesman sale cash deductions.
-- Do not apply independently of the matching UI/receipt regression checks.
create table private.bb_salesman_expense_deductions (
 expense_id text primary key references public.expenses(expense_id) on delete restrict,
 request_id uuid not null unique, fingerprint text not null,
 salesman_staff_id text not null references public.staff(staff_id), location_code text not null references public.locations(location_code),
 expense_date date not null,currency text not null check(currency in ('USD','KHR')),
 amount numeric not null check(amount>0 and amount=round(amount,case when currency='KHR' then 0 else 2 end)),
 description text not null,created_by uuid not null,created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 status text not null default 'AVAILABLE' check(status in ('AVAILABLE','CLAIMED','USED')),
 close_id text references public.daily_cash_closes(close_id) on delete restrict,
 check((status='AVAILABLE' and close_id is null) or (status in ('CLAIMED','USED') and close_id is not null))
);
alter table private.bb_salesman_expense_deductions enable row level security;
revoke all on private.bb_salesman_expense_deductions from public,anon,authenticated;
create index bb_salesman_expense_available_idx on private.bb_salesman_expense_deductions(salesman_staff_id,location_code,expense_date) where status='AVAILABLE';
create index bb_salesman_expense_close_idx on private.bb_salesman_expense_deductions(close_id) where close_id is not null;
create table private.bb_salesman_expense_close_snapshots (
 close_id text not null references public.daily_cash_closes(close_id) on delete restrict,
 expense_id text not null references public.expenses(expense_id) on delete restrict,
 description text not null,expense_date date not null,currency text not null check(currency in ('USD','KHR')),
 amount numeric not null check(amount>0),created_at timestamptz not null default now(),
 primary key(close_id,expense_id)
);
alter table private.bb_salesman_expense_close_snapshots enable row level security;
revoke all on private.bb_salesman_expense_close_snapshots from public,anon,authenticated;
alter table public.daily_cash_closes add column salesman_expense_deduction_usd numeric not null default 0 check(salesman_expense_deduction_usd>=0),
 add column salesman_expense_cash_usd numeric not null default 0 check(salesman_expense_cash_usd>=0),
 add column salesman_expense_cash_khr numeric not null default 0 check(salesman_expense_cash_khr>=0);

CREATE OR REPLACE FUNCTION public.bb_expense_create(p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_result jsonb;
  v_expense jsonb;
  v_daily_cash_entry_id text;
  v_source constant text:='Salesman Daily Sale Cash Collection';
  v_staff text:=btrim(coalesce(p_payload->>'salesmanStaffId',''));
  v_location text:=btrim(coalesce(p_payload->>'locationCode',''));
  v_request uuid;
  v_existing private.bb_salesman_expense_deductions%rowtype;
begin
  if not (
    public.bb_has_module_access('expenses','create')
    or public.bb_has_module_access('route.expense-add','create')
  ) then
    raise exception 'Expense create access denied';
  end if;

  if lower(btrim(coalesce(p_payload->>'paymentMethod','')))=lower(v_source) then
    if auth.uid() is null or not public.bb_is_active_user() then raise exception 'Active user required'; end if;
    if upper(trim(coalesce(p_payload->>'paymentStatus','PAID')))<>'PAID' then raise exception 'Salesman cash source requires a paid expense'; end if;
    if not public.bb_has_location_access(v_location) then raise exception 'Expense location access denied'; end if;
    if not exists(select 1 from public.locations l where l.location_code=v_location and l.active and l.salesperson_staff_id=v_staff) then raise exception 'Select the current salesman assigned to this location';end if;
    if coalesce(p_payload->>'expenseDate','')='' or (p_payload->>'expenseDate')::date>(now() at time zone 'Asia/Phnom_Penh')::date then raise exception 'Valid nonfuture expense date required';end if;
    if coalesce(p_payload->>'requestId','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'Unique expense request ID required';end if;
    v_request:=(p_payload->>'requestId')::uuid;
    perform pg_advisory_xact_lock(hashtext('BB_SALESMAN_EXPENSE:'||v_request::text));
    select * into v_existing from private.bb_salesman_expense_deductions where request_id=v_request;
    if found then
      if v_existing.created_by<>auth.uid() or v_existing.fingerprint<>md5(p_payload::text) then raise exception 'Request ID already used for different details';end if;
      return jsonb_build_object('success',true,'duplicate',true,'expense',public.bb_expense_json(v_existing.expense_id),'revision',public.bb_expense_revision(),'deductionStatus',v_existing.status);
    end if;
    if upper(coalesce(p_payload->>'currency','USD')) not in ('USD','KHR') or (p_payload->>'amount')::numeric is null or (p_payload->>'amount')::numeric<=0 or (p_payload->>'amount')::numeric<>round((p_payload->>'amount')::numeric,case when upper(coalesce(p_payload->>'currency','USD'))='KHR' then 0 else 2 end) then raise exception 'Invalid expense currency or precision';end if;
    v_result:=public.bb_expense_create_core_access_v1(p_payload||jsonb_build_object('paymentMethod',v_source));
    v_expense:=v_result->'expense';
    insert into private.bb_salesman_expense_deductions(expense_id,request_id,fingerprint,salesman_staff_id,location_code,expense_date,currency,amount,description,created_by)
    values(v_expense->>'expenseId',v_request,md5(p_payload::text),v_staff,v_location,(p_payload->>'expenseDate')::date,v_expense->>'currency',(v_expense->>'amount')::numeric,v_expense->>'description',auth.uid());
    return v_result||jsonb_build_object('deductionStatus','AVAILABLE');
  end if;
  v_result:=public.bb_expense_create_core_access_v1(p_payload);
  v_expense:=v_result->'expense';

  if upper(trim(coalesce(p_payload->>'paymentStatus','PAID')))='PAID'
     and lower(trim(coalesce(v_expense->>'paymentMethod','')))='cash' then
    v_daily_cash_entry_id:=public.bb_daily_cash_spend_internal(
      coalesce(v_expense->>'currency','USD'),
      coalesce((v_expense->>'amount')::numeric,0),
      coalesce((v_expense->>'exchangeRate')::numeric,1),
      'EXPENSE',
      coalesce(v_expense->>'expenseId',''),
      coalesce(v_expense->>'expenseId',''),
      null,
      null,
      'Cash expense: '||coalesce(v_expense->>'description','')
    );

    v_result:=v_result||jsonb_build_object(
      'dailyCashEntryId',v_daily_cash_entry_id
    );
  end if;

  return v_result;
end;
$function$
;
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
    into v_expense_count,v_expense_usd,v_expense_khr
    from private.bb_salesman_expense_deductions d
    join public.expenses e on e.expense_id=d.expense_id
    where d.expense_id=any(v_expense_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location
      and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date;
    if v_expense_count<>cardinality(v_expense_ids) then raise exception 'Expense is unavailable or belongs to a different salesman/location';end if;
    select coalesce(sum(p.amount) filter(where upper(p.currency)='USD'),0),coalesce(sum(p.amount) filter(where upper(p.currency)='KHR'),0)
    into v_gross_usd,v_gross_khr from public.payments p where p.invoice_id=any(v_ids) and lower(trim(p.payment_method))='cash' and lower(trim(p.payment_source))='invoice' and p.amount>0;
    select coalesce(sum(rf.amount) filter(where rf.currency='USD'),0),coalesce(sum(rf.amount) filter(where rf.currency='KHR'),0)
    into v_existing_refund_usd,v_existing_refund_khr from public.bb_invoice_direct_refunds rf where rf.refund_id=any(v_refund_ids);
    if v_expense_usd+v_existing_refund_usd>v_gross_usd or v_expense_khr+v_existing_refund_khr>v_gross_khr then raise exception 'Deductions cannot exceed selected sale cash in the same currency';end if;
    if v_expense_khr>0 and v_closing_rate<=0 then raise exception 'Closing exchange rate required for KHR deductions';end if;
    v_expense_equiv:=v_expense_usd+case when v_expense_khr>0 then v_expense_khr/v_closing_rate else 0 end;
    if v_expense_equiv>v_expected+0.000001 then raise exception 'Expenses exceed remaining gross collection';end if;
    v_expected:=v_expected-v_expense_equiv;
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
    insert into private.bb_salesman_expense_close_snapshots(close_id,expense_id,description,expense_date,currency,amount)
    select v_close_id,d.expense_id,d.description,d.expense_date,d.currency,d.amount from private.bb_salesman_expense_deductions d where d.close_id=v_close_id and d.status='CLAIMED';
    update public.daily_cash_closes set salesman_expense_deduction_usd=v_expense_equiv,salesman_expense_cash_usd=v_expense_usd,salesman_expense_cash_khr=v_expense_khr where close_id=v_close_id;
  end if;
  return jsonb_build_object(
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
CREATE OR REPLACE FUNCTION public.bb_salesman_refund_close_status_v1()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF upper(coalesce(new.status,''))='APPROVED' AND upper(coalesce(old.status,''))<>'APPROVED' THEN
   UPDATE public.bb_salesman_refund_deductions d SET status='USED',updated_at=now()
   WHERE d.close_id=new.close_id AND d.status='CLAIMED';
 ELSIF upper(coalesce(new.status,'')) IN ('REJECTED','CANCELLED','CANCELED')
   AND upper(coalesce(old.status,'')) NOT IN ('REJECTED','CANCELLED','CANCELED') THEN
   UPDATE public.bb_salesman_refund_deductions d SET status='AVAILABLE',close_id=NULL,updated_at=now()
   WHERE d.close_id=new.close_id AND d.status='CLAIMED';
 END IF;
 IF upper(coalesce(new.status,''))='APPROVED' AND upper(coalesce(old.status,''))<>'APPROVED' THEN
   UPDATE private.bb_salesman_expense_deductions SET status='USED',updated_at=now() WHERE close_id=new.close_id AND status='CLAIMED';
 ELSIF upper(coalesce(new.status,'')) IN ('REJECTED','CANCELLED','CANCELED') AND upper(coalesce(old.status,'')) NOT IN ('REJECTED','CANCELLED','CANCELED') THEN
   UPDATE private.bb_salesman_expense_deductions SET status='AVAILABLE',close_id=NULL,updated_at=now() WHERE close_id=new.close_id AND status='CLAIMED';
 END IF;
 RETURN new;
END;$function$
;

create or replace function public.bb_salesman_expense_locations_v1()
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not (public.bb_has_module_access('expenses','create') or public.bb_has_module_access('route.expense-add','create')) then raise exception 'Expense create access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('locationCode',l.location_code,'locationName',l.location_name,'salesmanStaffId',l.salesperson_staff_id,'salesmanName',s.staff_name) order by l.location_code) from public.locations l join public.staff s on s.staff_id=l.salesperson_staff_id where l.active and public.bb_has_location_access(l.location_code)),'[]'::jsonb);
end;$$;
revoke all on function public.bb_salesman_expense_locations_v1() from public,anon;
grant execute on function public.bb_salesman_expense_locations_v1() to authenticated;

create or replace function public.bb_salesman_expense_available_v1(p_salesman text,p_location text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','create') or not public.bb_has_location_access(p_location) then raise exception 'Collection access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_deductions d join public.expenses e on e.expense_id=d.expense_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date),'[]'::jsonb);
end;$$;
revoke all on function public.bb_salesman_expense_available_v1(text,text) from public,anon;
grant execute on function public.bb_salesman_expense_available_v1(text,text) to authenticated;

create or replace function public.bb_salesman_expense_close_details_v1(p_close_id text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not (public.bb_has_module_access('daily_cash_collection','view') or public.bb_has_module_access('admin_work','approve')) or not exists(select 1 from public.daily_cash_closes c where c.close_id=p_close_id and (c.requested_by_user_id=auth.uid() or public.bb_is_admin())) then raise exception 'Receipt access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount,'status',c.status) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_close_snapshots d join public.daily_cash_closes c on c.close_id=d.close_id where d.close_id=p_close_id),'[]'::jsonb);
end;$$;
revoke all on function public.bb_salesman_expense_close_details_v1(text) from public,anon;
grant execute on function public.bb_salesman_expense_close_details_v1(text) to authenticated;

-- Read-only consolidation: same customer, bank currency, invoice currency and
-- approved rate. The original transfer IDs remain the settlement sources.
create or replace function public.bb_customer_bank_consolidated_sources_v1(p_customer_id text)
returns jsonb language sql stable security invoker set search_path='' as $$
 select coalesce(jsonb_agg(to_jsonb(g) order by g.currency,g.invoice_currency,g.approved_exchange_rate),'[]'::jsonb)
 from (select currency,invoice_currency,approved_exchange_rate,sum(remaining_amount) as remaining_amount,
 sum(equivalent_remaining) as equivalent_remaining,
 jsonb_agg(jsonb_build_object('transactionId',transaction_id,'remainingAmount',remaining_amount,'equivalentRemaining',equivalent_remaining,'receivedDate',received_date,'bankName',bank_name) order by received_date,transaction_id) as sources
 from public.bb_customer_bank_balance_list_v2(p_customer_id)
 group by currency,invoice_currency,approved_exchange_rate) g;
$$;
revoke all on function public.bb_customer_bank_consolidated_sources_v1(text) from public,anon;
grant execute on function public.bb_customer_bank_consolidated_sources_v1(text) to authenticated;


-- Source: development/customer-balance-refund-candidate.sql
-- Candidate V2: customer wallet refunds paid from salesman collections.
-- Uses existing bank allocation ledger with explicit REFUND source, never creates a fake invoice payment.
create table private.bb_customer_balance_refunds(
 refund_id text primary key,
 request_id uuid not null unique,fingerprint text not null,
 customer_id text not null references public.customers(customer_id),
 customer_name text not null,
 salesman_staff_id text not null references public.staff(staff_id),
 location_code text not null references public.locations(location_code),
 refund_date date not null,currency text not null check(currency in ('USD','KHR')),
 amount numeric not null check(amount>0 and amount=round(amount,case when currency='KHR' then 0 else 2 end)),
 reason text not null,created_by uuid not null,created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 status text not null default 'AVAILABLE' check(status in ('AVAILABLE','CLAIMED','USED')),
 close_id text references public.daily_cash_closes(close_id) on delete restrict,
 check((status='AVAILABLE' and close_id is null) or (status in ('CLAIMED','USED') and close_id is not null))
);
alter table private.bb_customer_balance_refunds enable row level security;
revoke all on private.bb_customer_balance_refunds from public,anon,authenticated;
create index bb_customer_refunds_available_idx on private.bb_customer_balance_refunds(salesman_staff_id,location_code,refund_date) where status='AVAILABLE';
create index bb_customer_refunds_close_idx on private.bb_customer_balance_refunds(close_id) where close_id is not null;
create table private.bb_customer_balance_refund_close_snapshots(
 close_id text not null references public.daily_cash_closes(close_id) on delete restrict,
 refund_id text not null references private.bb_customer_balance_refunds(refund_id) on delete restrict,
 customer_name text not null,refund_date date not null,currency text not null check(currency in ('USD','KHR')),amount numeric not null check(amount>0),sources jsonb not null,
 primary key(close_id,refund_id)
);
alter table private.bb_customer_balance_refund_close_snapshots enable row level security;
revoke all on private.bb_customer_balance_refund_close_snapshots from public,anon,authenticated;
alter table public.bb_bank_balance_allocations drop constraint bb_bank_balance_allocations_payment_source_check;
alter table public.bb_bank_balance_allocations add constraint bb_bank_balance_allocations_payment_source_check check(payment_source in ('INVOICE','AR','REFUND'));
alter table public.daily_cash_closes add column customer_balance_refund_usd numeric not null default 0 check(customer_balance_refund_usd>=0),
 add column customer_balance_refund_cash_usd numeric not null default 0 check(customer_balance_refund_cash_usd>=0),
 add column customer_balance_refund_cash_khr numeric not null default 0 check(customer_balance_refund_cash_khr>=0);
create or replace view public.bb_bank_balance_snapshot as  WITH entitlements AS (
         SELECT t_1.transaction_id,
            t_1.customer_id,
            t_1.amount AS share_amount
           FROM bb_verified_bank_transactions t_1
          WHERE NOT (EXISTS ( SELECT 1
                   FROM bb_bank_outlet_shares s_1
                  WHERE s_1.transaction_id = t_1.transaction_id))
        UNION ALL
         SELECT s_1.transaction_id,
            s_1.customer_id,
            s_1.allocated_amount
           FROM bb_bank_outlet_shares s_1
        ), spent AS (
         SELECT a.transaction_id,
            COALESCE(cr.customer_id, p.customer_id, t_1.customer_id) AS customer_id,
            COALESCE(sum(a.applied_bank_amount), 0::numeric) AS spent
           FROM bb_bank_balance_allocations a
             JOIN bb_verified_bank_transactions t_1 ON t_1.transaction_id = a.transaction_id
             LEFT JOIN payments p ON p.payment_id = a.payment_id
             LEFT JOIN private.bb_customer_balance_refunds cr ON a.payment_source='REFUND' AND cr.refund_id=a.payment_id
          WHERE a.reversed_at IS NULL
          GROUP BY a.transaction_id, (COALESCE(cr.customer_id, p.customer_id, t_1.customer_id))
        )
 SELECT t.transaction_id,
    e.customer_id,
    t.currency,
    t.invoice_currency,
    t.approved_exchange_rate,
    t.received_date,
    e.share_amount::numeric(18,4) AS original_amount,
        CASE
            WHEN t.status = 'USED'::text THEN e.share_amount
            WHEN t.status = 'CANCELLED'::text THEN 0::numeric
            ELSE COALESCE(s.spent, 0::numeric)
        END AS used_amount,
        CASE
            WHEN t.status = 'AVAILABLE'::text THEN GREATEST(0::numeric, e.share_amount - COALESCE(s.spent, 0::numeric))
            ELSE 0::numeric
        END AS remaining_amount,
    t.status
   FROM entitlements e
     JOIN bb_verified_bank_transactions t ON t.transaction_id = e.transaction_id
     LEFT JOIN spent s ON s.transaction_id = e.transaction_id AND s.customer_id = e.customer_id;
CREATE OR REPLACE FUNCTION private.bb_bank_guard_payment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 tid text:=upper(trim(coalesce(new.transaction_id,'')));
 reg public.bb_verified_bank_transactions%rowtype;
 inv text;
 rate numeric;
 debit numeric;
 spent numeric;
 remains numeric;
 tolerance numeric;
 outlet_limit numeric;
 outlet_spent numeric;
 source text:=upper(trim(coalesce(new.payment_source,'')));
begin
 if tid='' then
   if lower(trim(coalesce(new.payment_method,'')))='bank' then raise exception 'Bank Transaction ID required'; end if;
   return new;
 end if;
 perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||tid));
 -- Nonbank references must stay unique too, even without the old index.
 if lower(trim(coalesce(new.payment_method,'')))<>'bank' then
   if exists(select 1 from public.payments p where upper(trim(coalesce(p.transaction_id,'')))=tid)
   then raise exception 'Transaction ID already exists'; end if;
   return new;
 end if;
 if exists(select 1 from public.company_deposits where upper(trim(coalesce(collection_transaction_id,'')))=tid)
 then raise exception 'Bank Transaction ID already used by company deposit'; end if;
 select * into reg from public.bb_verified_bank_transactions where upper(trim(transaction_id))=tid for update;
 if not found then
  -- Only a registered, AVAILABLE wallet may reuse its real transfer ID.
  -- For unregistered/manual IDs keep the original strict uniqueness rule.
  if exists(select 1 from public.payments p where upper(trim(coalesce(p.transaction_id,'')))=tid)
  then raise exception 'Transaction ID already exists'; end if;
  if not public.bb_is_admin() then
   raise exception 'Manual Bank Transaction ID is Admin-only. Staff must choose an Admin-registered bank payment.';
  end if;
  return new;
 end if;
 if source not in ('INVOICE','RECEIVABLE') then
  raise exception 'Verified customer bank balance must be used from Invoice or A/R collection';
 end if;
 if reg.status<>'AVAILABLE' then raise exception 'Verified bank balance already fully used or cancelled'; end if;

 if nullif(new.customer_id,'') is null then
   raise exception 'Bank payment customer is required';
 end if;
 if exists(select 1 from public.bb_bank_outlet_shares s where s.transaction_id=reg.transaction_id) then
   if not exists(select 1 from public.bb_bank_outlet_shares s
       where s.transaction_id=reg.transaction_id and s.customer_id=new.customer_id) then
     raise exception 'Customer has no approved share of this bank receipt';
   end if;
 elsif new.customer_id<>reg.customer_id then
   raise exception 'Verified bank balance belongs to another customer';
 end if;
 inv:=upper(trim(coalesce(new.currency,'')));
 if inv not in ('USD','KHR') then raise exception 'Unsupported invoice currency'; end if;
 rate:=case when reg.currency=inv then 1
   when coalesce(reg.approved_exchange_rate,0)>1 then reg.approved_exchange_rate
   else new.exchange_rate end;
 if reg.currency<>inv then
  if rate is null or rate<=1 or abs(coalesce(new.exchange_rate,0)-rate)>0.000001 then
   raise exception 'Payment exchange rate must match the approved or invoice exchange rate';
  end if;
 end if;
 if reg.bank_name is not null and lower(trim(coalesce(new.bank_payment,'')))<>lower(trim(reg.bank_name)) then
  raise exception 'Verified bank receiving bank does not match';
 end if;
 if coalesce(new.amount,0)<=0 then raise exception 'Bank balance usage amount must be positive'; end if;
 debit:=case when reg.currency=inv then new.amount
   when reg.currency='KHR' then new.amount*rate
   else new.amount/rate end;
 select coalesce(sum(a.applied_bank_amount),0) into spent
 from public.bb_bank_balance_allocations a where a.transaction_id=reg.transaction_id and a.reversed_at is null;
 remains:=reg.amount-spent;
 tolerance:=case when reg.currency='KHR' then 0.5 else 0.005 end;
 outlet_limit:=null;
 outlet_spent:=0;
 select s.allocated_amount INTO outlet_limit
 from public.bb_bank_outlet_shares s
 where s.transaction_id=reg.transaction_id AND s.customer_id=new.customer_id;
 if outlet_limit is not null then
   select coalesce(sum(a.applied_bank_amount),0) INTO outlet_spent
   from public.bb_bank_balance_allocations a
   left join public.payments p on p.payment_id=a.payment_id
   left join private.bb_customer_balance_refunds cr on a.payment_source='REFUND' and cr.refund_id=a.payment_id
   where a.transaction_id=reg.transaction_id and coalesce(cr.customer_id,p.customer_id)=new.customer_id
     and a.reversed_at is null;
   if outlet_spent>=outlet_limit or debit>outlet_limit-outlet_spent+tolerance then
     raise exception 'Outlet bank balance insufficient: remaining % %',
       greatest(outlet_limit-outlet_spent,0),reg.currency;
   end if;
 end if;
 if remains<=0 or debit>remains+tolerance then
   raise exception 'Bank balance insufficient: remaining % %',greatest(remains,0),reg.currency;
 end if;
 debit:=least(debit,remains);
 if outlet_limit is not null THEN debit:=least(debit,outlet_limit-outlet_spent); END IF;
 insert into public.bb_bank_balance_allocations(transaction_id,payment_id,payment_source,
   applied_bank_amount,applied_invoice_amount,invoice_currency)
 values(reg.transaction_id,new.payment_id,case when source='INVOICE' then 'INVOICE' else 'AR' end,
   debit,new.amount,inv);
 new.actual_bank_amount:=debit;
 new.actual_bank_currency:=reg.currency;
 new.approved_bank_rate:=rate;
 if remains-debit<=tolerance then
  update public.bb_verified_bank_transactions set status='USED',
   used_payment_id=new.payment_id,used_at=now() where transaction_id=reg.transaction_id;
 end if;
 return new;
end $function$
;
CREATE OR REPLACE FUNCTION private.bb_wallet_close_small_remainder_v1(p_tid text, p_reason text)
 RETURNS numeric
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
declare
 t public.bb_verified_bank_transactions%rowtype;
 a public.bb_bank_balance_allocations%rowtype;
 v_remaining numeric; v_round numeric; v_owner text; v_limit numeric; v_owner_spent numeric;
begin
 perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||upper(btrim(p_tid))));
 select * into t from public.bb_verified_bank_transactions where transaction_id=p_tid for update;
 if not found or t.status not in ('AVAILABLE','USED') then return 0; end if;
 select t.amount-coalesce(sum(x.applied_bank_amount),0) into v_remaining
 from public.bb_bank_balance_allocations x where x.transaction_id=t.transaction_id and x.reversed_at is null;
 v_round:=private.bb_wallet_rounding_amount_v1(t.currency,v_remaining);
 if v_round=0 then return 0; end if;
 -- Attach rounding to one real active allocation. Never consume an untouched receipt.
 -- For shared receipts, the entire remaining amount must belong to that allocation's outlet.
 for a in select x.* from public.bb_bank_balance_allocations x
 join public.payments p on p.payment_id=x.payment_id
 where x.transaction_id=t.transaction_id and x.reversed_at is null
 order by x.created_at desc,x.allocation_id desc
 loop
  select p.customer_id into v_owner from public.payments p where p.payment_id=a.payment_id;
  if exists(select 1 from public.bb_bank_outlet_shares s where s.transaction_id=t.transaction_id) then
   select s.allocated_amount into v_limit from public.bb_bank_outlet_shares s
    where s.transaction_id=t.transaction_id and s.customer_id=v_owner;
   if not found then continue; end if;
   select coalesce(sum(x.applied_bank_amount),0) into v_owner_spent
    from public.bb_bank_balance_allocations x left join public.payments p on p.payment_id=x.payment_id
    left join private.bb_customer_balance_refunds cr on x.payment_source='REFUND' and cr.refund_id=x.payment_id
    where x.transaction_id=t.transaction_id and x.reversed_at is null and coalesce(cr.customer_id,p.customer_id)=v_owner;
   if v_limit-v_owner_spent<v_round then continue; end if;
  elsif v_owner is distinct from t.customer_id then continue;
  end if;
  update public.bb_bank_balance_allocations
   set applied_bank_amount=applied_bank_amount+v_round,rounding_bank_amount=rounding_bank_amount+v_round
   where allocation_id=a.allocation_id and reversed_at is null;
  if not found then raise exception 'Wallet rounding allocation changed';end if;
  update public.bb_verified_bank_transactions
   set status='USED',used_payment_id=coalesce(used_payment_id,a.payment_id),used_at=coalesce(used_at,now())
   where transaction_id=t.transaction_id;
  insert into public.bb_audit_log(actor_user_id,actor_name,module,action,record_type,record_id,reference_no,reason,before_state,after_state,metadata)
   values(auth.uid(),coalesce(nullif(public.bb_actor_name(),''),'BIG BROTHER wallet policy'),'cash_bank','wallet_small_balance_rounding','bb_bank_balance_allocations',a.allocation_id::text,t.transaction_id,p_reason,
    jsonb_build_object('walletRemaining',v_remaining,'allocation',to_jsonb(a),'receiptStatus',t.status),
    jsonb_build_object('walletRemaining',0,'allocation',(select to_jsonb(x) from public.bb_bank_balance_allocations x where x.allocation_id=a.allocation_id),'receiptStatus','USED'),
    jsonb_build_object('currency',t.currency,'roundingAmount',v_round,'paymentId',a.payment_id,'customerId',v_owner,'threshold',case when t.currency='KHR' then 500 else 0.10 end));
  return v_round;
 end loop;
 return 0;
end $function$
;
CREATE OR REPLACE FUNCTION private.bb_wallet_round_after_allocation_v1()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
begin
 if tg_op<>'INSERT' or tg_relid<>'public.bb_bank_balance_allocations'::regclass then raise exception 'Invalid wallet rounding trigger context';end if;
 if new.payment_source='REFUND' then return null;end if;
 if exists(select 1 from public.bb_bank_balance_allocations a where a.allocation_id=new.allocation_id and a.reversed_at is null) then
  perform private.bb_wallet_close_small_remainder_v1(new.transaction_id,'Automatic small balance closure after registered bank use');
 end if;
 return null;
end $function$
;

create or replace function public.bb_customer_balance_refund_save_v1(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_actor uuid:=auth.uid(); v_request uuid; v_old private.bb_customer_balance_refunds%rowtype;
 v_customer text:=btrim(coalesce(p_payload->>'customerId','')); v_name text; v_location text;
 v_salesman text:=btrim(coalesce(p_payload->>'salesmanStaffId',''));
 v_currency text:=upper(btrim(coalesce(p_payload->>'currency','')));
 v_date date:=nullif(p_payload->>'refundDate','')::date;
 v_amount numeric:=nullif(p_payload->>'amount','')::numeric; v_reason text:=btrim(coalesce(p_payload->>'reason',''));
 v_ids text[]; v_id text; v_reg public.bb_verified_bank_transactions%rowtype; v_row record;
 v_available numeric; v_global numeric; v_left numeric; v_take numeric; v_refund text; v_sources jsonb:='[]'::jsonb;
begin
 if v_actor is null or not public.bb_is_admin() or not public.bb_has_module_access('accounts_receivable','edit') then raise exception 'Admin A/R edit permission is required for a confirmed customer balance refund';end if;
 if coalesce(p_payload->>'requestId','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'Unique refund request ID required';end if;
 v_request:=(p_payload->>'requestId')::uuid;
 perform pg_advisory_xact_lock(hashtext('BB_CUSTOMER_REFUND:'||v_request::text));
 select * into v_old from private.bb_customer_balance_refunds where request_id=v_request;
 if found then
  if v_old.created_by<>v_actor or v_old.fingerprint<>md5(p_payload::text) then raise exception 'Refund request ID was already used for different details';end if;
  return jsonb_build_object('success',true,'duplicate',true,'refundId',v_old.refund_id,'amount',v_old.amount,'currency',v_old.currency,'status',v_old.status);
 end if;
 if v_currency not in ('USD','KHR') or v_amount is null or v_amount<=0 or v_amount<>round(v_amount,case when v_currency='KHR' then 0 else 2 end) then raise exception 'Valid positive refund amount and currency required';end if;
 if v_date is null or v_date>(now() at time zone 'Asia/Phnom_Penh')::date or length(v_reason) not between 3 and 1000 then raise exception 'Valid refund date and reason required';end if;
 if coalesce((p_payload->>'cashPaidConfirmed')::boolean,false) is not true then raise exception 'Confirm that the salesman already returned the physical cash';end if;
 select c.customer_name,c.location_code into v_name,v_location from public.customers c where c.customer_id=v_customer and c.active=true for share;
 if not found or not public.bb_has_location_access(v_location) then raise exception 'Customer or location access denied';end if;
 if not exists(select 1 from public.locations l where l.location_code=v_location and l.active=true and l.salesperson_staff_id=v_salesman) then raise exception 'Refund salesman must match the assigned customer location';end if;
 if jsonb_typeof(p_payload->'transactionIds') is distinct from 'array' or jsonb_array_length(p_payload->'transactionIds') not between 1 and 100 then raise exception 'Select 1 to 100 original bank receipts';end if;
 select array_agg(distinct upper(btrim(value)) order by upper(btrim(value))) into v_ids from jsonb_array_elements_text(p_payload->'transactionIds') where btrim(value)<>'';
 if coalesce(cardinality(v_ids),0)<>jsonb_array_length(p_payload->'transactionIds') then raise exception 'Invalid or repeated receipt ID';end if;
 -- Same lock and lock order as registered multi-bank invoice settlement.
 foreach v_id in array v_ids loop
  perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||v_id));
  select * into v_reg from public.bb_verified_bank_transactions where transaction_id=v_id for update;
  if not found or v_reg.status<>'AVAILABLE' or v_reg.currency<>v_currency or coalesce(v_reg.received_date,v_reg.created_at::date)>v_date then raise exception 'Receipt unavailable, wrong currency, or received after refund date: %',v_id;end if;
  if exists(select 1 from public.ar_payment_requests a where upper(btrim(coalesce(a.transaction_id,'')))=v_id and lower(coalesce(a.status,''))='processing') then raise exception 'Receipt has a pending receivable request: %',v_id;end if;
  select remaining_amount into v_available from public.bb_bank_balance_snapshot where transaction_id=v_id and customer_id=v_customer and status='AVAILABLE';
  if not found or v_available<=0 then raise exception 'No available customer balance for receipt %',v_id;end if;
 end loop;
 select coalesce(sum(remaining_amount),0) into v_available from public.bb_bank_balance_snapshot where transaction_id=any(v_ids) and customer_id=v_customer and status='AVAILABLE' and currency=v_currency;
 if v_amount>v_available then raise exception 'Refund exceeds selected available customer balance: % %',v_available,v_currency;end if;
 v_refund:=public.bb_next_prefixed_id('private.bb_customer_balance_refunds'::regclass,'refund_id','CBR',6);
 insert into private.bb_customer_balance_refunds(refund_id,request_id,fingerprint,customer_id,customer_name,salesman_staff_id,location_code,refund_date,currency,amount,reason,created_by)
 values(v_refund,v_request,md5(p_payload::text),v_customer,coalesce(v_name,v_customer),v_salesman,v_location,v_date,v_currency,v_amount,v_reason,v_actor);
 v_left:=v_amount;
 for v_row in select s.transaction_id,s.remaining_amount from public.bb_bank_balance_snapshot s where s.transaction_id=any(v_ids) and s.customer_id=v_customer and s.status='AVAILABLE' order by s.received_date,s.transaction_id loop
  exit when v_left=0;
  select t.amount-coalesce((select sum(a.applied_bank_amount) from public.bb_bank_balance_allocations a where a.transaction_id=t.transaction_id and a.reversed_at is null),0) into v_global from public.bb_verified_bank_transactions t where t.transaction_id=v_row.transaction_id;
  v_take:=least(v_left,v_row.remaining_amount,v_global);
  if v_take<=0 then raise exception 'Receipt has inconsistent remaining balance';end if;
  insert into public.bb_bank_balance_allocations(transaction_id,payment_id,payment_source,applied_bank_amount,applied_invoice_amount,invoice_currency)
  values(v_row.transaction_id,v_refund,'REFUND',v_take,v_take,v_currency);
  if v_global=v_take then update public.bb_verified_bank_transactions set status='USED',used_at=coalesce(used_at,now()) where transaction_id=v_row.transaction_id;end if;
  v_sources:=v_sources||jsonb_build_array(jsonb_build_object('transactionId',v_row.transaction_id,'amount',v_take));
  v_left:=v_left-v_take;
 end loop;
 if v_left<>0 then raise exception 'Refund source amounts do not reconcile';end if;
 return jsonb_build_object('success',true,'refundId',v_refund,'amount',v_amount,'currency',v_currency,'status','AVAILABLE','sources',v_sources);
end;$$;
revoke all on function public.bb_customer_balance_refund_save_v1(jsonb) from public,anon;
grant execute on function public.bb_customer_balance_refund_save_v1(jsonb) to authenticated;

create or replace function public.bb_customer_balance_refund_available_v1(p_salesman text,p_location text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','create') or not public.bb_has_location_access(p_location) then raise exception 'Collection access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount) order by d.refund_date,d.refund_id)
 from private.bb_customer_balance_refunds d where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb);
end;$$;
revoke all on function public.bb_customer_balance_refund_available_v1(text,text) from public,anon;
grant execute on function public.bb_customer_balance_refund_available_v1(text,text) to authenticated;

create or replace function public.bb_customer_balance_refund_close_details_v1(p_close_id text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not (public.bb_has_module_access('daily_cash_collection','view') or public.bb_has_module_access('admin_work','approve')) or not exists(select 1 from public.daily_cash_closes c where c.close_id=p_close_id and (c.requested_by_user_id=auth.uid() or public.bb_is_admin())) then raise exception 'Receipt access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount,'sources',d.sources) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refund_close_snapshots d where d.close_id=p_close_id),'[]'::jsonb);
end;$$;
revoke all on function public.bb_customer_balance_refund_close_details_v1(text) from public,anon;
grant execute on function public.bb_customer_balance_refund_close_details_v1(text) to authenticated;


-- Source: development/customer-balance-refund-close-candidate.sql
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
    into v_expense_count,v_expense_usd,v_expense_khr
    from private.bb_salesman_expense_deductions d
    join public.expenses e on e.expense_id=d.expense_id
    where d.expense_id=any(v_expense_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location
      and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date;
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
    if v_expense_usd+v_customer_refund_usd+v_existing_refund_usd>v_gross_usd or v_expense_khr+v_customer_refund_khr+v_existing_refund_khr>v_gross_khr then raise exception 'Deductions cannot exceed selected sale cash in the same currency';end if;
    if v_expense_khr+v_customer_refund_khr>0 and v_closing_rate<=0 then raise exception 'Closing exchange rate required for KHR deductions';end if;
    v_expense_equiv:=v_expense_usd+case when v_expense_khr>0 then v_expense_khr/v_closing_rate else 0 end;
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
    insert into private.bb_salesman_expense_close_snapshots(close_id,expense_id,description,expense_date,currency,amount)
    select v_close_id,d.expense_id,d.description,d.expense_date,d.currency,d.amount from private.bb_salesman_expense_deductions d where d.close_id=v_close_id and d.status='CLAIMED';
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
CREATE OR REPLACE FUNCTION public.bb_salesman_refund_close_status_v1()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
 IF upper(coalesce(new.status,''))='APPROVED' AND upper(coalesce(old.status,''))<>'APPROVED' THEN
   UPDATE public.bb_salesman_refund_deductions d SET status='USED',updated_at=now()
   WHERE d.close_id=new.close_id AND d.status='CLAIMED';
 ELSIF upper(coalesce(new.status,'')) IN ('REJECTED','CANCELLED','CANCELED')
   AND upper(coalesce(old.status,'')) NOT IN ('REJECTED','CANCELLED','CANCELED') THEN
   UPDATE public.bb_salesman_refund_deductions d SET status='AVAILABLE',close_id=NULL,updated_at=now()
   WHERE d.close_id=new.close_id AND d.status='CLAIMED';
 END IF;
 IF upper(coalesce(new.status,''))='APPROVED' AND upper(coalesce(old.status,''))<>'APPROVED' THEN
   UPDATE private.bb_salesman_expense_deductions SET status='USED',updated_at=now() WHERE close_id=new.close_id AND status='CLAIMED';
 ELSIF upper(coalesce(new.status,'')) IN ('REJECTED','CANCELLED','CANCELED') AND upper(coalesce(old.status,'')) NOT IN ('REJECTED','CANCELLED','CANCELED') THEN
   UPDATE private.bb_salesman_expense_deductions SET status='AVAILABLE',close_id=NULL,updated_at=now() WHERE close_id=new.close_id AND status='CLAIMED';
 END IF;
 IF upper(coalesce(new.status,''))='APPROVED' AND upper(coalesce(old.status,''))<>'APPROVED' THEN
   UPDATE private.bb_customer_balance_refunds SET status='USED',updated_at=now() WHERE close_id=new.close_id AND status='CLAIMED';
 ELSIF upper(coalesce(new.status,'')) IN ('REJECTED','CANCELLED','CANCELED') AND upper(coalesce(old.status,'')) NOT IN ('REJECTED','CANCELLED','CANCELED') THEN
   UPDATE private.bb_customer_balance_refunds SET status='AVAILABLE',close_id=NULL,updated_at=now() WHERE close_id=new.close_id AND status='CLAIMED';
 END IF;
 RETURN new;
END;$function$
;


-- Source: development/customer-balance-refund-context.sql
create or replace function public.bb_customer_balance_refund_context_v1(p_customer_id text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v jsonb;
begin
 if auth.uid() is null or not public.bb_is_admin() or not public.bb_has_module_access('accounts_receivable','edit') then raise exception 'Admin A/R edit permission required';end if;
 select jsonb_build_object('customerId',c.customer_id,'customer',c.customer_name,'locationCode',l.location_code,'salesmanStaffId',s.staff_id,'salesmanName',s.staff_name)
 into v from public.customers c join public.locations l on l.location_code=c.location_code and l.active join public.staff s on s.staff_id=l.salesperson_staff_id
 where c.customer_id=p_customer_id and c.active and public.bb_has_location_access(l.location_code);
 if v is null then raise exception 'No authorized assigned salesman for this customer';end if;
 return v;
end;$$;
revoke all on function public.bb_customer_balance_refund_context_v1(text) from public,anon;
grant execute on function public.bb_customer_balance_refund_context_v1(text) to authenticated;


-- Source: development/scoped-invoice-refund-availability.sql
create or replace function public.bb_salesman_invoice_refunds_for_close_v1(p_salesman text,p_location text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','create') or not public.bb_has_location_access(p_location) then raise exception 'Cash collection access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'invoiceNo',i.invoice_no,'amountUSD',d.amount_usd) order by d.created_at,d.refund_id) from public.bb_salesman_refund_deductions d join public.invoices i on i.invoice_id=d.invoice_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb);
end;$$;
revoke all on function public.bb_salesman_invoice_refunds_for_close_v1(text,text) from public,anon;
grant execute on function public.bb_salesman_invoice_refunds_for_close_v1(text,text) to authenticated;


-- Source: development/admin-cash-deduction-review.sql
CREATE OR REPLACE FUNCTION public.bb_admin_pending_daily_cash()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_rows jsonb;
begin
  if not public.bb_has_module_access('admin_work','view') then
    raise exception 'Admin Work access denied';
  end if;

  select coalesce(jsonb_agg(q.row_json order by q.close_date desc,q.close_id desc),'[]'::jsonb)
  into v_rows
  from (
    select c.close_date,c.close_id,
      jsonb_build_object(
        'requestId',c.close_id,
        'closeId',c.close_id,
        'requestDate',coalesce(c.close_date::text,c.created_at::text),
        'createdAt',c.created_at::text,
        'salesman',coalesce(c.requested_by_name_snapshot,''),
        'groupCount',1,
        'invoiceCount',coalesce(c.invoice_count,0),
        'cashUSD',coalesce(c.actual_cash_usd,0),
        'cashKHR',coalesce(c.actual_cash_khr,0),
        'expectedUSD',coalesce(c.expected_usd,0),
        'grossExpectedUSD',coalesce(nullif(c.gross_expected_usd,0),c.expected_usd,0),
        'invoiceRefundUSD',coalesce(c.salesman_refund_deduction_usd,0),
        'expenseDeductionUSD',c.salesman_expense_deduction_usd,
        'customerRefundUSD',c.customer_balance_refund_usd,
        'expenseLines',coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_close_snapshots d where d.close_id=c.close_id),'[]'::jsonb),
        'customerRefundLines',coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount,'sources',d.sources) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refund_close_snapshots d where d.close_id=c.close_id),'[]'::jsonb),
        'actualCashUSD',coalesce(c.actual_cash_usd,0),
        'actualCashKHR',coalesce(c.actual_cash_khr,0),
        'closingRate',coalesce(c.closing_exchange_rate,0),
        'actualEquivalentUSD',coalesce(c.actual_equivalent_usd,0),
        'differenceUSD',coalesce(c.difference_usd,0),
        'closeMethod',coalesce(c.close_method,''),
        'bankAccount',coalesce(c.company_bank_account,''),
        'transactionId',coalesce(c.bank_transaction_id,''),
        'depositRate',coalesce(c.deposit_exchange_rate,0),
        'bankDepositUSD',coalesce(c.bank_deposit_usd,0),
        'expectedBankUSD',coalesce(c.expected_bank_usd,0),
        'bankDifferenceUSD',coalesce(c.bank_difference_usd,0),
        'status',coalesce(c.status,''),
        'note',coalesce(c.note,''),
        'invoices',coalesce((
          select jsonb_agg(jsonb_build_object(
            'invoiceId',ci.invoice_id,
            'invoiceNo',ci.invoice_no_snapshot,
            'invoiceDate',coalesce(ci.invoice_date::text,i.invoice_date::text),
            'customer',coalesce(ci.customer_name_snapshot,i.customer_name_snapshot,''),
            'salesperson',coalesce(ci.salesperson_name_snapshot,i.salesperson_name_snapshot,''),
            'locationCode',coalesce(ci.location_code,i.location_code,''),
            'originalInvoiceCurrency',coalesce(i.currency,ci.invoice_currency,'USD'),
            'originalInvoiceAmount',coalesce(i.grand_total,ci.invoice_cash_amount,0),
            'originalInvoiceUSD',case when upper(coalesce(i.currency,ci.invoice_currency,'USD'))='KHR' and coalesce(i.exchange_rate,ci.invoice_exchange_rate,0)>0
              then coalesce(i.grand_total,ci.invoice_cash_amount,0)/coalesce(i.exchange_rate,ci.invoice_exchange_rate)
              else coalesce(i.grand_total,ci.invoice_cash_amount,0) end,
            'originalInvoiceExchangeRate',coalesce(i.exchange_rate,ci.invoice_exchange_rate,0),
            'exchangeRate',coalesce(ci.invoice_exchange_rate,i.exchange_rate,0),
            'currency',coalesce(ci.invoice_currency,i.currency,'USD'),
            'amount',coalesce(ci.invoice_cash_amount,i.amount_paid,0),
            'expectedUSD',coalesce(ci.expected_usd,case when upper(coalesce(i.currency,'USD'))='KHR' and i.exchange_rate>0 then i.amount_paid/i.exchange_rate else i.amount_paid end)
          ) order by ci.invoice_no_snapshot)
          from public.daily_cash_close_invoices ci
          join public.invoices i on i.invoice_id=ci.invoice_id
          where ci.close_id=c.close_id
        ),'[]'::jsonb)
      ) row_json
    from public.daily_cash_closes c
    where lower(coalesce(c.status,'')) in ('pending','processing')
  ) q;

  return jsonb_build_object('success',true,'requests',v_rows,'access',public.bb_admin_work_access_profile());
end;
$function$
;


-- Source: development/customer-balance-consolidation.sql
-- Consolidated balance is a durable source grouping, never a second credit or receipt.
create table private.bb_customer_balance_groups (
 group_id text primary key, customer_id text not null references public.customers(customer_id),
 currency text not null check(currency in ('USD','KHR')), invoice_currency text not null check(invoice_currency in ('USD','KHR')),
 approved_exchange_rate numeric not null check(approved_exchange_rate>0),
 created_by uuid not null,created_at timestamptz not null default now(),
 unique(customer_id,currency,invoice_currency,approved_exchange_rate),
 unique(group_id,customer_id)
);
create table private.bb_customer_balance_group_sources (
 group_id text not null,customer_id text not null,transaction_id text not null references public.bb_verified_bank_transactions(transaction_id) on delete restrict,
 added_by uuid not null,added_at timestamptz not null default now(),
 primary key(customer_id,transaction_id),
 foreign key(group_id,customer_id) references private.bb_customer_balance_groups(group_id,customer_id) on delete restrict
);
alter table private.bb_customer_balance_groups enable row level security;
alter table private.bb_customer_balance_group_sources enable row level security;
revoke all on private.bb_customer_balance_groups,private.bb_customer_balance_group_sources from public,anon,authenticated;

create or replace function public.bb_customer_balance_group_save_v1(p_customer_id text,p_transaction_ids text[])
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_customer text:=btrim(coalesce(p_customer_id,''));v_location text;v_ids text[];v_id text;v_row record;
 v_group text;v_currency text;v_invoice_currency text;v_rate numeric;v_other text;v_total numeric;
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('accounts_receivable','edit') then raise exception 'A/R edit permission required';end if;
 select c.location_code into v_location from public.customers c where c.customer_id=v_customer and c.active for share;
 if not found or not public.bb_has_location_access(v_location) then raise exception 'Customer location access denied';end if;
 if coalesce(cardinality(p_transaction_ids),0) not between 2 and 100 then raise exception 'Select 2 to 100 original receipts to consolidate';end if;
 select array_agg(distinct upper(btrim(t)) order by upper(btrim(t))) into v_ids from unnest(p_transaction_ids) t where btrim(t)<>'';
 if coalesce(cardinality(v_ids),0)<>cardinality(p_transaction_ids) then raise exception 'Invalid or repeated receipt ID';end if;
 foreach v_id in array v_ids loop
  perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||v_id));
  perform 1 from public.bb_verified_bank_transactions t where t.transaction_id=v_id for update;
  select s.currency,coalesce(s.invoice_currency,s.currency) invoice_currency,case when s.currency=coalesce(s.invoice_currency,s.currency) then 1 else s.approved_exchange_rate end rate,s.remaining_amount into v_row
  from public.bb_bank_balance_snapshot s where s.transaction_id=v_id and s.customer_id=v_customer and s.status='AVAILABLE' and s.remaining_amount>0;
  if not found or coalesce(v_row.rate,0)<=0 then raise exception 'Receipt is not an available balance for this customer: %',v_id;end if;
  if v_currency is null then v_currency:=v_row.currency;v_invoice_currency:=v_row.invoice_currency;v_rate:=v_row.rate;
  elsif (v_currency,v_invoice_currency,v_rate) is distinct from (v_row.currency,v_row.invoice_currency,v_row.rate) then raise exception 'Only compatible currency and approved-rate balances may be consolidated';end if;
 end loop;
 perform pg_advisory_xact_lock(hashtext('BB_BALANCE_GROUP:'||v_customer||':'||v_currency||':'||v_invoice_currency||':'||v_rate::text));
 select g.group_id into v_group from private.bb_customer_balance_groups g where g.customer_id=v_customer and g.currency=v_currency and g.invoice_currency=v_invoice_currency and g.approved_exchange_rate=v_rate;
 if v_group is null then
  v_group:=public.bb_next_prefixed_id('private.bb_customer_balance_groups'::regclass,'group_id','CBG',6);
  insert into private.bb_customer_balance_groups(group_id,customer_id,currency,invoice_currency,approved_exchange_rate,created_by) values(v_group,v_customer,v_currency,v_invoice_currency,v_rate,auth.uid());
 end if;
 foreach v_id in array v_ids loop
  select s.group_id into v_other from private.bb_customer_balance_group_sources s where s.customer_id=v_customer and s.transaction_id=v_id;
  if found and v_other<>v_group then raise exception 'Receipt belongs to another consolidation; review original receipt currency';end if;
  insert into private.bb_customer_balance_group_sources(group_id,customer_id,transaction_id,added_by) values(v_group,v_customer,v_id,auth.uid()) on conflict(customer_id,transaction_id) do nothing;
 end loop;
 select coalesce(sum(s.remaining_amount),0) into v_total from private.bb_customer_balance_group_sources x join public.bb_bank_balance_snapshot s on s.customer_id=x.customer_id and s.transaction_id=x.transaction_id where x.group_id=v_group;
 return jsonb_build_object('success',true,'groupId',v_group,'currency',v_currency,'remainingAmount',v_total);
end;$$;
revoke all on function public.bb_customer_balance_group_save_v1(text,text[]) from public,anon;
grant execute on function public.bb_customer_balance_group_save_v1(text,text[]) to authenticated;

create or replace function public.bb_customer_balance_group_list_v1(p_customer_id text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v_location text;
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('accounts_receivable','view') then raise exception 'A/R view permission required';end if;
 select c.location_code into v_location from public.customers c where c.customer_id=p_customer_id and c.active;
 if not found or not public.bb_has_location_access(v_location) then raise exception 'Customer location access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('groupId',g.group_id,'currency',g.currency,'invoiceCurrency',g.invoice_currency,'exchangeRate',g.approved_exchange_rate,'remainingAmount',coalesce(z.total,0),'sources',z.sources) order by g.group_id)
 from private.bb_customer_balance_groups g
 cross join lateral (select sum(s.remaining_amount) total,coalesce(jsonb_agg(jsonb_build_object('transactionId',x.transaction_id,'remainingAmount',coalesce(s.remaining_amount,0),'receivedDate',s.received_date) order by s.received_date,x.transaction_id),'[]'::jsonb) sources
 from private.bb_customer_balance_group_sources x left join public.bb_bank_balance_snapshot s on s.customer_id=x.customer_id and s.transaction_id=x.transaction_id where x.group_id=g.group_id) z
 where g.customer_id=p_customer_id),'[]'::jsonb);
end;$$;
revoke all on function public.bb_customer_balance_group_list_v1(text) from public,anon;
grant execute on function public.bb_customer_balance_group_list_v1(text) to authenticated;


-- Source: development/customer-balance-bank-assistant-list.sql
CREATE OR REPLACE FUNCTION public.bb_ar_bank_assistant_list_v1()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_balances jsonb;
  v_invoices jsonb;
  v_all boolean;
BEGIN
  IF auth.uid() IS NULL OR NOT public.bb_has_module_access('accounts_receivable','view') THEN
    RAISE EXCEPTION 'Accounts Receivable view access required';
  END IF;
  v_all := public.bb_has_module_access('route.ar-all','view');
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'transactionId',b.transaction_id,
    'customerId',b.customer_id,'customer',c.customer_name,'locationCode',c.location_code,
    'payer',coalesce(t.payer_name,''),'receivedDate',b.received_date,
    'bankName',coalesce(t.bank_name,''),'currency',b.currency,
    'invoiceCurrency',coalesce(b.invoice_currency,b.currency),
    'exchangeRate',coalesce(b.approved_exchange_rate,1),
    'originalAmount',b.original_amount,'usedAmount',b.used_amount,
    'remainingAmount',b.remaining_amount,
    'consolidationId',coalesce((select g.group_id from private.bb_customer_balance_group_sources g where g.customer_id=b.customer_id and g.transaction_id=b.transaction_id),''),
    'equivalentRemaining',case
       when b.currency=coalesce(b.invoice_currency,b.currency) then b.remaining_amount
       when b.currency='KHR' then b.remaining_amount/nullif(b.approved_exchange_rate,0)
       else b.remaining_amount*b.approved_exchange_rate end
  ) ORDER BY b.received_date,b.transaction_id,b.customer_id),'[]'::jsonb)
  INTO v_balances
  FROM public.bb_bank_balance_snapshot b
  JOIN public.bb_verified_bank_transactions t ON t.transaction_id=b.transaction_id
  JOIN public.customers c ON c.customer_id=b.customer_id AND c.active=true
  WHERE b.status='AVAILABLE' AND b.remaining_amount>0 AND t.status='AVAILABLE'
    AND (public.bb_is_admin() OR
       (v_all AND private.bb_ar_has_assigned_location(c.location_code)) OR
       (NOT v_all AND private.bb_ar_has_assigned_location(c.location_code)));

  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'invoiceId',i.invoice_id,'invoiceNo',i.invoice_no,'invoiceDate',i.invoice_date,
    'customerId',i.customer_id,'customer',i.customer_name_snapshot,
    'locationCode',c.location_code,'saleLocationCode',i.location_code,'currency',i.currency,'outstanding',i.outstanding,
    'pendingRequestId',coalesce(pr.request_id,'')
  ) ORDER BY i.invoice_date,i.invoice_no,i.invoice_id),'[]'::jsonb)
  INTO v_invoices
  FROM public.invoices i
  JOIN public.customers c ON c.customer_id=i.customer_id
  LEFT JOIN LATERAL (
    SELECT r.request_id FROM public.ar_request_allocations a
    JOIN public.ar_payment_requests r ON r.request_id=a.request_id
    WHERE a.invoice_id=i.invoice_id AND lower(coalesce(r.status,''))='processing'
    ORDER BY r.created_at DESC LIMIT 1
  ) pr ON true
  WHERE i.outstanding>0
    AND lower(btrim(coalesce(i.payment_method,''))) IN
       ('credit','partially paid in cash','partially paid in bank')
    AND (public.bb_is_admin()
       OR (v_all AND private.bb_ar_has_assigned_location(c.location_code))
       OR (NOT v_all AND private.bb_ar_has_assigned_location(c.location_code)))
    AND EXISTS (SELECT 1 FROM public.bb_bank_balance_snapshot b
       JOIN public.bb_verified_bank_transactions t ON t.transaction_id=b.transaction_id
       WHERE b.customer_id=i.customer_id AND b.status='AVAILABLE'
         AND b.remaining_amount>0 AND t.status='AVAILABLE');

  RETURN jsonb_build_object('success',true,'balances',v_balances,'invoices',v_invoices,
    'canSubmit',public.bb_has_module_access('accounts_receivable','create'),
    'canApprove',public.bb_is_admin() AND public.bb_has_module_access('accounts_receivable','approve'),
    'canConsolidate',public.bb_has_module_access('accounts_receivable','edit'),
    'canRefund',public.bb_is_admin() AND public.bb_has_module_access('accounts_receivable','edit'),
    'scope',case when public.bb_is_admin() then 'ADMIN'
       else 'ASSIGNED_LOCATIONS' end);
END;
$function$
;


-- Source: development/customer-balance-consolidated-ar-payment.sql
-- One existing A/R request, several immutable original bank sources.
create table private.bb_ar_consolidated_request_sources (
 request_id text not null references public.ar_payment_requests(request_id) on delete restrict,
 group_id text not null references private.bb_customer_balance_groups(group_id),
 transaction_id text not null references public.bb_verified_bank_transactions(transaction_id),
 bank_name text not null,received_date date not null,amount numeric not null check(amount>0),
 payment_id text references public.payments(payment_id),
 primary key(request_id,transaction_id)
);
alter table private.bb_ar_consolidated_request_sources enable row level security;
revoke all on private.bb_ar_consolidated_request_sources from public,anon,authenticated;
create index bb_ar_consolidated_source_tx_idx on private.bb_ar_consolidated_request_sources(transaction_id);

create or replace function public.bb_ar_consolidated_submit_v1(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 g private.bb_customer_balance_groups%rowtype; r record; v_ids text[]; v_id text;
 v_alloc jsonb; v_total numeric:=0; v_left numeric; v_take numeric; v_cap numeric; v_plan jsonb:='[]'::jsonb;
 v_request text; v_inv public.invoices%rowtype; v_seen text[]:='{}'; v_n int:=0; v_amount numeric; v_precision int;
 v_customer text:=btrim(coalesce(p_payload->>'customerId','')); v_name text; v_location text;
 v_anchor text; v_bank text; v_staff text:=public.bb_actor_staff_id(); v_actor text:=public.bb_actor_name();
begin
 if auth.uid() is null or not public.bb_has_module_access('accounts_receivable','view') or not public.bb_has_module_access('accounts_receivable','create') then raise exception 'A/R submission access denied';end if;
 select * into g from private.bb_customer_balance_groups where group_id=p_payload->>'groupId' and customer_id=v_customer;
 if not found then raise exception 'Saved customer consolidation not found';end if;
 select customer_name,location_code into v_name,v_location from public.customers where customer_id=v_customer and active;
 if not found or not (public.bb_is_admin() or private.bb_ar_has_assigned_location(v_location)) then raise exception 'Customer access denied';end if;
 if jsonb_typeof(p_payload->'allocations') is distinct from 'array' or jsonb_array_length(p_payload->'allocations') not between 1 and 50 then raise exception 'Select 1 to 50 invoices';end if;
 -- Lock all original receipt IDs in canonical order before any invoice locks.
 select array_agg(transaction_id order by transaction_id) into v_ids from private.bb_customer_balance_group_sources where group_id=g.group_id;
 foreach v_id in array coalesce(v_ids,'{}') loop
   perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||v_id));
   perform 1 from public.bb_verified_bank_transactions where transaction_id=v_id for update;
 end loop;
 v_precision:=case when g.invoice_currency='KHR' then 0 else 2 end;
 for v_alloc in select value from jsonb_array_elements(p_payload->'allocations') order by value->>'invoiceId' loop
   v_id:=btrim(coalesce(v_alloc->>'invoiceId',''));
   if v_id='' or v_id=any(v_seen) then raise exception 'Duplicate or missing invoice';end if;
   v_seen:=array_append(v_seen,v_id);
   v_amount:=(v_alloc->>'amount')::numeric;
   select * into v_inv from public.invoices where invoice_id=v_id for update;
   if not found or v_inv.customer_id<>v_customer or v_inv.currency<>g.invoice_currency or v_inv.outstanding<=0 or lower(btrim(v_inv.payment_method)) not in ('credit','partially paid in cash','partially paid in bank') then raise exception 'Invoice is not eligible';end if;
   if v_amount is null or v_amount<=0 or v_amount<>round(v_amount,v_precision) or v_amount>v_inv.outstanding then raise exception 'Invalid invoice allocation amount';end if;
   if exists(select 1 from public.ar_request_allocations a join public.ar_payment_requests q on q.request_id=a.request_id where a.invoice_id=v_id and lower(q.status)='processing') then raise exception 'Invoice already has pending payment request';end if;
   v_total:=v_total+v_amount;v_n:=v_n+1;
 end loop;
 v_left:=v_total;
 for r in select s.*,t.bank_name as actual_bank from public.bb_bank_balance_snapshot s join public.bb_verified_bank_transactions t on t.transaction_id=s.transaction_id
   where s.customer_id=v_customer and s.transaction_id=any(v_ids) and s.status='AVAILABLE' and t.status='AVAILABLE' and s.remaining_amount>0
   and s.currency=g.currency and coalesce(s.invoice_currency,s.currency)=g.invoice_currency
   and (case when s.currency=g.invoice_currency then 1 else s.approved_exchange_rate end)=g.approved_exchange_rate
   and t.received_date is not null and nullif(btrim(t.bank_name),'') is not null
   and not exists(select 1 from public.ar_payment_requests q where q.transaction_id=s.transaction_id and lower(q.status)='processing')
   and not exists(select 1 from private.bb_ar_consolidated_request_sources x join public.ar_payment_requests q on q.request_id=x.request_id where x.transaction_id=s.transaction_id and lower(q.status)='processing')
   order by s.received_date,s.transaction_id loop
   exit when v_left=0;
   v_cap:=trunc(case when g.currency=g.invoice_currency then r.remaining_amount when g.currency='KHR' then r.remaining_amount/g.approved_exchange_rate else r.remaining_amount*g.approved_exchange_rate end,v_precision);
   v_take:=least(v_left,v_cap);if v_take<=0 then continue;end if;
   if v_anchor is null then v_anchor:=r.transaction_id;v_bank:=r.actual_bank;end if;
   v_plan:=v_plan||jsonb_build_array(jsonb_build_object('transactionId',r.transaction_id,'bankName',r.actual_bank,'receivedDate',r.received_date,'amount',v_take));
   v_left:=v_left-v_take;
 end loop;
 if v_left<>0 then raise exception 'Insufficient eligible consolidated balance; refresh Bank Assistant';end if;
 v_request:=public.bb_next_prefixed_id('public.ar_payment_requests'::regclass,'request_id','ARR',5);
 insert into public.ar_payment_requests(request_id,request_date,customer_id,customer_name_snapshot,currency,request_type,payment_method,bank_payment,transaction_id,note,requested_by_staff_id,requested_by_name_snapshot,requested_by_user_id,status)
 values(v_request,(now() at time zone 'Asia/Phnom_Penh')::date,v_customer,v_name,g.invoice_currency,'Bank Assistant','Bank',v_bank,v_anchor,'Consolidation '||g.group_id||'. '||left(coalesce(p_payload->>'note',''),300),v_staff,v_actor,auth.uid(),'Processing');
 v_n:=0;
 for v_alloc in select value from jsonb_array_elements(p_payload->'allocations') order by value->>'invoiceId' loop
   v_n:=v_n+1;
   insert into public.ar_request_allocations(request_allocation_id,request_id,invoice_id,invoice_no_snapshot,requested_amount,currency)
   select v_request||'-'||lpad(v_n::text,2,'0'),v_request,invoice_id,invoice_no,(v_alloc->>'amount')::numeric,g.invoice_currency from public.invoices where invoice_id=v_alloc->>'invoiceId';
 end loop;
 for v_alloc in select value from jsonb_array_elements(v_plan) loop
   insert into private.bb_ar_consolidated_request_sources(request_id,group_id,transaction_id,bank_name,received_date,amount)
   values(v_request,g.group_id,v_alloc->>'transactionId',v_alloc->>'bankName',(v_alloc->>'receivedDate')::date,(v_alloc->>'amount')::numeric);
 end loop;
 return jsonb_build_object('success',true,'requestId',v_request,'groupId',g.group_id,'totalAmount',v_total,'invoiceCount',v_n,'currency',g.invoice_currency,'sources',v_plan,'status','Processing');
end;$$;
revoke all on function public.bb_ar_consolidated_submit_v1(jsonb) from public,anon;
grant execute on function public.bb_ar_consolidated_submit_v1(jsonb) to authenticated;

create or replace function public.bb_ar_consolidated_clear_v1(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 q public.ar_payment_requests%rowtype; g private.bb_customer_balance_groups%rowtype;
 src record; a record; v_inv public.invoices%rowtype; v_first public.invoices%rowtype; v_reg public.bb_verified_bank_transactions%rowtype;
 v_id text; v_total numeric:=0; v_plan_total numeric; v_available numeric; v_rate numeric; v_remaining numeric; v_take numeric;
 v_payment text; v_payments jsonb:='[]'; v_first_payment text; v_applied jsonb:='{}'; v_already numeric; v_idx int; v_count int:=0;
 v_actor text:=public.bb_actor_name();v_staff text:=public.bb_actor_staff_id();v_date date:=(now() at time zone 'Asia/Phnom_Penh')::date;
begin
 if auth.uid() is null or not public.bb_is_admin() or not public.bb_has_module_access('accounts_receivable','approve') then raise exception 'Admin approval required';end if;
 select * into q from public.ar_payment_requests where request_id=btrim(coalesce(p_payload->>'requestId','')) for update;
 if not found or q.request_type<>'Bank Assistant' or lower(q.status)<>'processing' then raise exception 'Request is no longer Processing';end if;
 if lower(coalesce(p_payload->>'paymentMethod',''))<>'bank' or coalesce(nullif(btrim(p_payload->>'transactionId'),''),q.transaction_id)<>q.transaction_id or coalesce(nullif(btrim(p_payload->>'bankPayment'),''),q.bank_payment)<>q.bank_payment then raise exception 'Original registered bank sources cannot be changed';end if;
 select gg.* into g from private.bb_customer_balance_groups gg join private.bb_ar_consolidated_request_sources s on s.group_id=gg.group_id where s.request_id=q.request_id limit 1;
 if not found or g.customer_id<>q.customer_id or g.invoice_currency<>q.currency then raise exception 'Invalid consolidation request';end if;
 for src in select * from private.bb_ar_consolidated_request_sources where request_id=q.request_id order by transaction_id loop
   perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||src.transaction_id));
   select * into v_reg from public.bb_verified_bank_transactions where transaction_id=src.transaction_id for update;
   if not found or v_reg.status<>'AVAILABLE' or v_reg.bank_name is distinct from src.bank_name or v_reg.received_date is distinct from src.received_date or v_reg.currency<>g.currency or coalesce(v_reg.invoice_currency,v_reg.currency)<>g.invoice_currency or (case when g.currency=g.invoice_currency then 1 else v_reg.approved_exchange_rate end)<>g.approved_exchange_rate then raise exception 'Original receipt changed: %',src.transaction_id;end if;
   select case when g.currency=g.invoice_currency then remaining_amount when g.currency='KHR' then remaining_amount/g.approved_exchange_rate else remaining_amount*g.approved_exchange_rate end into v_available from public.bb_bank_balance_snapshot where transaction_id=src.transaction_id and customer_id=q.customer_id and status='AVAILABLE';
   if not found or v_available<src.amount then raise exception 'Insufficient original receipt balance: %',src.transaction_id;end if;
 end loop;
 for a in select * from public.ar_request_allocations where request_id=q.request_id order by invoice_id loop
   select * into v_inv from public.invoices where invoice_id=a.invoice_id for update;
   if not found or v_inv.customer_id<>q.customer_id or v_inv.currency<>q.currency or a.currency<>q.currency or a.requested_amount<=0 or a.requested_amount>v_inv.outstanding or lower(btrim(v_inv.payment_method)) not in ('credit','partially paid in cash','partially paid in bank') then raise exception 'Invoice changed: %',a.invoice_id;end if;
   if v_count=0 then v_first:=v_inv;end if;
   v_count:=v_count+1;v_total:=v_total+a.requested_amount;
 end loop;
 select sum(amount) into v_plan_total from private.bb_ar_consolidated_request_sources where request_id=q.request_id;
 if v_count=0 or v_plan_total is distinct from v_total then raise exception 'Consolidated source plan does not reconcile';end if;
 for src in select * from private.bb_ar_consolidated_request_sources where request_id=q.request_id order by received_date,transaction_id loop
   v_rate:=case when g.currency=g.invoice_currency then coalesce(nullif(v_first.exchange_rate,0),1) else g.approved_exchange_rate end;
   v_payment:=public.bb_next_prefixed_id('public.payments'::regclass,'payment_id','PAY',4);
   if v_first_payment is null then v_first_payment:=v_payment;end if;
   insert into public.payments(payment_id,invoice_id,invoice_no_snapshot,payment_date,customer_id,customer_name_snapshot,location_code,salesperson_staff_id,salesperson_name_snapshot,payment_method,bank_payment,currency,exchange_rate,amount,physical_cash_usd,physical_cash_khr,note,transaction_id,entered_by_staff_id,entered_by_name_snapshot,approved_by_name_snapshot,payment_source,entered_by_user_id,approved_by_user_id)
   values(v_payment,case when v_count=1 then v_first.invoice_id else null end,(select string_agg(invoice_no_snapshot,', ' order by invoice_id) from public.ar_request_allocations where request_id=q.request_id),v_date,q.customer_id,q.customer_name_snapshot,case when v_count=1 then v_first.location_code else null end,q.requested_by_staff_id,q.requested_by_name_snapshot,'Bank',src.bank_name,q.currency,v_rate,src.amount,0,0,'Consolidated Bank Assistant '||q.request_id||'; bank received '||src.received_date::text,src.transaction_id,v_staff,v_actor,v_actor,'Receivable',auth.uid(),auth.uid());
   v_remaining:=src.amount;v_idx:=0;
   for a in select * from public.ar_request_allocations where request_id=q.request_id order by invoice_id loop
     exit when v_remaining=0;
     v_already:=coalesce((v_applied->>a.invoice_id)::numeric,0);
     v_take:=least(v_remaining,a.requested_amount-v_already);
     if v_take<=0 then continue;end if;
     v_idx:=v_idx+1;
     insert into public.payment_allocations(allocation_id,payment_id,invoice_id,invoice_no_snapshot,applied_amount,currency) values(v_payment||'-'||lpad(v_idx::text,2,'0'),v_payment,a.invoice_id,a.invoice_no_snapshot,v_take,q.currency);
     v_applied:=jsonb_set(v_applied,array[a.invoice_id],to_jsonb(v_already+v_take),true);
     v_remaining:=v_remaining-v_take;
   end loop;
   if v_remaining<>0 then raise exception 'Payment allocation did not reconcile';end if;
   update private.bb_ar_consolidated_request_sources set payment_id=v_payment where request_id=q.request_id and transaction_id=src.transaction_id;
   v_payments:=v_payments||jsonb_build_array(v_payment);
 end loop;
 for a in select * from public.ar_request_allocations where request_id=q.request_id order by invoice_id loop
   if coalesce((v_applied->>a.invoice_id)::numeric,0)<>a.requested_amount then raise exception 'Incomplete invoice allocation';end if;
   update public.invoices set amount_paid=least(grand_total,amount_paid+a.requested_amount),outstanding=greatest(grand_total-least(grand_total,amount_paid+a.requested_amount),0),credit_amount=greatest(grand_total-least(grand_total,amount_paid+a.requested_amount),0),status=case when greatest(grand_total-least(grand_total,amount_paid+a.requested_amount),0)<=0 then 'Paid' else 'Processing' end where invoice_id=a.invoice_id;
 end loop;
 update public.ar_payment_requests set status='Cleared',reviewed_by_name_snapshot=v_actor,reviewed_by_user_id=auth.uid(),reviewed_at=now(),payment_id=v_first_payment,payment_method='Bank',reject_reason=null where request_id=q.request_id;
 return jsonb_build_object('success',true,'requestId',q.request_id,'paymentId',v_first_payment,'paymentIds',v_payments,'paymentMethod','Bank','approvedBy',v_actor,'paymentDate',v_date,'invoiceCount',v_count,'totalAmount',v_total,'currency',q.currency);
end;$$;
revoke all on function public.bb_ar_consolidated_clear_v1(jsonb) from public,anon,authenticated;

CREATE OR REPLACE FUNCTION public.bb_ar_bank_assistant_clear_v1(p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_request public.ar_payment_requests%ROWTYPE;
  v_reg public.bb_verified_bank_transactions%ROWTYPE;
  v_a public.ar_request_allocations%ROWTYPE;
  v_inv public.invoices%ROWTYPE;
  v_first public.invoices%ROWTYPE;
  v_tx text;
  v_bank text:=nullif(btrim(coalesce(p_payload->>'bankPayment','')),'');
  v_payment_id text;
  v_currency text;
  v_available numeric;
  v_total numeric:=0;
  v_count int:=0;
  v_idx int:=0;
  v_date date:=(now() AT TIME ZONE 'Asia/Phnom_Penh')::date;
  v_actor text:=public.bb_actor_name();
  v_staff text:=public.bb_actor_staff_id();
  v_invoice_names text;
  v_rate numeric;
BEGIN
  IF auth.uid() IS NULL OR NOT public.bb_is_admin()
     OR NOT public.bb_has_module_access('accounts_receivable','approve')
  THEN RAISE EXCEPTION 'Only Admin can approve Bank Assistant recommendations'; END IF;
  SELECT * INTO v_request FROM public.ar_payment_requests
   WHERE request_id=btrim(coalesce(p_payload->>'requestId','')) FOR UPDATE;
  IF NOT FOUND OR v_request.request_type<>'Bank Assistant'
    THEN RAISE EXCEPTION 'Not a Bank Assistant request'; END IF;
  IF lower(coalesce(v_request.status,''))<>'processing'
    THEN RAISE EXCEPTION 'Request already reviewed'; END IF;
  IF lower(btrim(coalesce(p_payload->>'paymentMethod',''))) <>'bank'
    THEN RAISE EXCEPTION 'Bank Assistant recommendations must clear by registered Bank only'; END IF;
  if exists(select 1 from private.bb_ar_consolidated_request_sources where request_id=v_request.request_id) then return public.bb_ar_consolidated_clear_v1(p_payload);end if;
  v_tx:=upper(btrim(coalesce(v_request.transaction_id,'')));
  IF v_tx='' OR (nullif(btrim(coalesce(p_payload->>'transactionId','')),'') IS NOT NULL
      AND upper(btrim(p_payload->>'transactionId'))<>v_tx)
    THEN RAISE EXCEPTION 'The registered bank transaction cannot be replaced during approval'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||v_tx));
  SELECT * INTO v_reg FROM public.bb_verified_bank_transactions t
    WHERE upper(btrim(t.transaction_id))=v_tx FOR UPDATE;
  IF NOT FOUND OR v_reg.status<>'AVAILABLE'
    THEN RAISE EXCEPTION 'Registered bank receipt was already consumed or cancelled'; END IF;
  IF v_reg.bank_name IS NOT NULL AND lower(btrim(v_reg.bank_name))<>lower(coalesce(v_bank,''))
    THEN RAISE EXCEPTION 'Actual receiving bank does not match Bank Register'; END IF;
  IF v_bank IS NULL THEN RAISE EXCEPTION 'Enter the actual receiving Bank name'; END IF;
  IF v_reg.received_date IS NULL THEN RAISE EXCEPTION 'Registered bank received date is missing'; END IF;

  SELECT b.invoice_currency,case
    when b.currency=coalesce(b.invoice_currency,b.currency) then b.remaining_amount
    when b.currency='KHR' then b.remaining_amount/nullif(b.approved_exchange_rate,0)
    else b.remaining_amount*b.approved_exchange_rate end
  INTO v_currency,v_available FROM public.bb_bank_balance_snapshot b
  WHERE b.transaction_id=v_reg.transaction_id AND b.customer_id=v_request.customer_id
     AND b.status='AVAILABLE' AND b.remaining_amount>0;
  IF NOT FOUND OR v_available<=0 THEN RAISE EXCEPTION 'No available outlet allocation for this receipt'; END IF;
  IF v_request.currency<>v_currency THEN RAISE EXCEPTION 'Registered bank currency changed after request'; END IF;

  FOR v_a IN SELECT * FROM public.ar_request_allocations
    WHERE request_id=v_request.request_id ORDER BY invoice_id LOOP
    SELECT * INTO v_inv FROM public.invoices WHERE invoice_id=v_a.invoice_id FOR UPDATE;
    IF NOT FOUND OR v_inv.customer_id<>v_request.customer_id
      THEN RAISE EXCEPTION 'Invoice no longer belongs to the selected customer'; END IF;
    IF v_a.currency<>v_request.currency OR v_inv.currency<>v_request.currency
      THEN RAISE EXCEPTION 'Invoice currency mismatch in recommendation'; END IF;
    IF v_a.requested_amount<=0 OR v_a.requested_amount>v_inv.outstanding+0.000001
      THEN RAISE EXCEPTION 'Invoice % outstanding changed; review this request again',v_inv.invoice_no; END IF;
    IF v_count=0 THEN v_first:=v_inv; END IF;
    v_count:=v_count+1;
    v_total:=v_total+v_a.requested_amount;
  END LOOP;
  IF v_count=0 OR v_total>v_available+0.000001
    THEN RAISE EXCEPTION 'Insufficient registered balance at approval. Refresh Bank Assistant'; END IF;
  v_rate:=case when v_reg.currency=v_request.currency
    then coalesce(nullif(v_first.exchange_rate,0),1)
    else v_reg.approved_exchange_rate end;
  IF v_rate<=0 THEN RAISE EXCEPTION 'Invalid approved bank exchange rate'; END IF;
  SELECT string_agg(a.invoice_no_snapshot,', ' ORDER BY a.invoice_id) INTO v_invoice_names
   FROM public.ar_request_allocations a WHERE a.request_id=v_request.request_id;
  v_payment_id:=public.bb_next_prefixed_id('public.payments'::regclass,'payment_id','PAY',4);
  INSERT INTO public.payments(
    payment_id,invoice_id,invoice_no_snapshot,payment_date,customer_id,customer_name_snapshot,
    location_code,salesperson_staff_id,salesperson_name_snapshot,payment_method,bank_payment,
    bank_reference,currency,exchange_rate,amount,physical_cash_usd,physical_cash_khr,
    note,transaction_id,entered_by_staff_id,entered_by_name_snapshot,approved_by_name_snapshot,
    payment_source,entered_by_user_id,approved_by_user_id)
  VALUES(v_payment_id,case when v_count=1 then v_first.invoice_id else null end,
    v_invoice_names,v_date,v_request.customer_id,v_request.customer_name_snapshot,
    case when v_count=1 then v_first.location_code else null end,
    v_request.requested_by_staff_id,v_request.requested_by_name_snapshot,'Bank',v_bank,
    nullif(btrim(coalesce(p_payload->>'bankReference','')),''),
    v_request.currency,v_rate,v_total,0,0,
    'Bank Assistant '||v_request.request_id||'; bank received '||v_reg.received_date::text||
       '; Admin approved '||v_date::text,
    v_reg.transaction_id,v_staff,v_actor,v_actor,'Receivable',auth.uid(),auth.uid());

  FOR v_a IN SELECT * FROM public.ar_request_allocations
    WHERE request_id=v_request.request_id ORDER BY invoice_id LOOP
    v_idx:=v_idx+1;
    INSERT INTO public.payment_allocations(
      allocation_id,payment_id,invoice_id,invoice_no_snapshot,applied_amount,currency)
    VALUES(v_payment_id||'-'||lpad(v_idx::text,2,'0'),v_payment_id,
      v_a.invoice_id,v_a.invoice_no_snapshot,v_a.requested_amount,v_request.currency);
    UPDATE public.invoices SET
      amount_paid=least(grand_total,amount_paid+v_a.requested_amount),
      outstanding=greatest(grand_total-least(grand_total,amount_paid+v_a.requested_amount),0),
      credit_amount=greatest(grand_total-least(grand_total,amount_paid+v_a.requested_amount),0),
      status=case when greatest(grand_total-least(grand_total,amount_paid+v_a.requested_amount),0)<=0
         then 'Paid' else 'Processing' end
    WHERE invoice_id=v_a.invoice_id;
  END LOOP;
  UPDATE public.ar_payment_requests SET
     status='Cleared',reviewed_by_name_snapshot=v_actor,
     reviewed_by_user_id=auth.uid(),reviewed_at=now(),payment_id=v_payment_id,
     payment_method='Bank',bank_payment=v_bank,
     bank_reference=nullif(btrim(coalesce(p_payload->>'bankReference','')),''),
     reject_reason=NULL
  WHERE request_id=v_request.request_id;
  RETURN jsonb_build_object('success',true,'requestId',v_request.request_id,
    'paymentId',v_payment_id,'paymentMethod','Bank','approvedBy',v_actor,
    'paymentDate',v_date,'bankReceivedDate',v_reg.received_date,
    'invoiceCount',v_count,'totalAmount',v_total,'currency',v_request.currency);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.bb_ar_request_detail(p_request_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_r public.ar_payment_requests%rowtype; v_alloc jsonb;
begin
  if not public.bb_has_module_access('accounts_receivable','approve') then
    raise exception 'Accounts Receivable approval access denied';
  end if;

  select * into v_r from public.ar_payment_requests where lower(request_id)=lower(trim(coalesce(p_request_id,''))) limit 1;
  if not found then raise exception 'Request was not found'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'requestAllocationId',a.request_allocation_id,
    'invoiceId',a.invoice_id,
    'invoiceNo',a.invoice_no_snapshot,
    'requestedAmount',a.requested_amount,
    'currency',a.currency
  ) order by a.request_allocation_id),'[]'::jsonb)
  into v_alloc
  from public.ar_request_allocations a
  where a.request_id=v_r.request_id;

  return jsonb_build_object('success',true,'request',jsonb_build_object(
    'requestId',v_r.request_id,
    'requestDate',coalesce(v_r.request_date::text,''),
    'customerId',coalesce(v_r.customer_id,''),
    'customer',coalesce(v_r.customer_name_snapshot,''),
    'currency',v_r.currency,
    'requestType',coalesce(v_r.request_type,''),
    'paymentMethod',coalesce(v_r.payment_method,'Direct Request'),
    'bankPayment',coalesce(v_r.bank_payment,''),
    'bankReference',coalesce(v_r.bank_reference,''),
    'transactionId',coalesce(v_r.transaction_id,''),
    'note',coalesce(v_r.note,''),
    'salesmanName',coalesce(v_r.requested_by_name_snapshot,''),
    'status',coalesce(v_r.status,''),
    'consolidatedSources',coalesce((select jsonb_agg(jsonb_build_object('transactionId',s.transaction_id,'groupId',s.group_id,'bankName',s.bank_name,'receivedDate',s.received_date,'amount',s.amount,'paymentId',s.payment_id) order by s.received_date,s.transaction_id) from private.bb_ar_consolidated_request_sources s where s.request_id=v_r.request_id),'[]'::jsonb),
    'allocations',v_alloc
  ));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.bb_ar_bank_assistant_submit_v1(p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_tx text:=upper(btrim(coalesce(p_payload->>'transactionId','')));
  v_customer text:=btrim(coalesce(p_payload->>'customerId',''));
  v_reg public.bb_verified_bank_transactions%ROWTYPE;
  v_invoice public.invoices%ROWTYPE;
  v_item jsonb;
  v_id text;
  v_seen text[]:=array[]::text[];
  v_currency text;
  v_amount numeric;
  v_total numeric:=0;
  v_available numeric;
  v_count integer:=0;
  v_idx integer:=0;
  v_request_id text;
  v_actor text:=public.bb_actor_name();
  v_staff text:=public.bb_actor_staff_id();
  v_all boolean;
  v_precision integer;
  v_customer_name text;
BEGIN
  IF auth.uid() IS NULL OR NOT public.bb_has_module_access('accounts_receivable','view')
     OR NOT public.bb_has_module_access('accounts_receivable','create')
  THEN RAISE EXCEPTION 'A/R recommendation submission access denied'; END IF;
  IF length(v_tx)<4 OR length(v_tx)>160 OR v_customer=''
    THEN RAISE EXCEPTION 'Select one registered bank receipt and customer'; END IF;
  IF jsonb_typeof(p_payload->'allocations') IS DISTINCT FROM 'array'
     OR jsonb_array_length(p_payload->'allocations') NOT BETWEEN 1 AND 50
  THEN RAISE EXCEPTION 'Select 1–50 invoices for this bank receipt'; END IF;

  v_all:=public.bb_has_module_access('route.ar-all','view');
  IF NOT EXISTS(SELECT 1 FROM public.customers c
    WHERE c.customer_id=v_customer AND c.active=true
    AND (public.bb_is_admin()
      OR (v_all AND private.bb_ar_has_assigned_location(c.location_code))
      OR (NOT v_all AND private.bb_ar_has_assigned_location(c.location_code))))
  THEN RAISE EXCEPTION 'Customer outside authorized A/R scope'; END IF;
  SELECT c.customer_name INTO v_customer_name FROM public.customers c WHERE c.customer_id=v_customer;
  PERFORM pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||v_tx));
  SELECT * INTO v_reg FROM public.bb_verified_bank_transactions t
     WHERE upper(btrim(t.transaction_id))=v_tx FOR UPDATE;
  IF NOT FOUND OR v_reg.status<>'AVAILABLE'
    THEN RAISE EXCEPTION 'Registered bank balance is no longer available'; END IF;
  if exists(select 1 from private.bb_ar_consolidated_request_sources s join public.ar_payment_requests q on q.request_id=s.request_id where s.transaction_id=v_reg.transaction_id and lower(q.status)='processing') then raise exception 'Receipt is reserved by a pending consolidated request';end if;
  IF v_reg.received_date IS NULL
    THEN RAISE EXCEPTION 'Bank received date is missing; correct the Bank Register before submitting'; END IF;
  IF EXISTS(SELECT 1 FROM public.bb_bank_outlet_shares s WHERE s.transaction_id=v_reg.transaction_id) THEN
    IF NOT EXISTS(SELECT 1 FROM public.bb_bank_outlet_shares s
       WHERE s.transaction_id=v_reg.transaction_id AND s.customer_id=v_customer)
    THEN RAISE EXCEPTION 'Customer has no approved share of this receipt'; END IF;
  ELSIF v_reg.customer_id<>v_customer THEN
    RAISE EXCEPTION 'Registered receipt belongs to another customer';
  END IF;

  SELECT b.invoice_currency,
    case when b.currency=coalesce(b.invoice_currency,b.currency) then b.remaining_amount
      when b.currency='KHR' then b.remaining_amount/nullif(b.approved_exchange_rate,0)
      else b.remaining_amount*b.approved_exchange_rate end
  INTO v_currency,v_available FROM public.bb_bank_balance_snapshot b
  WHERE b.transaction_id=v_reg.transaction_id AND b.customer_id=v_customer
    AND b.status='AVAILABLE' AND b.remaining_amount>0;
  IF NOT FOUND OR v_available IS NULL OR v_available<=0
    THEN RAISE EXCEPTION 'Registered balance was consumed or not allocated to this customer'; END IF;
  v_currency:=upper(v_currency);
  v_precision:=case when v_currency='KHR' then 0 else 2 end;

  FOR v_item IN SELECT x.value FROM jsonb_array_elements(p_payload->'allocations') x(value)
      ORDER BY x.value->>'invoiceId' LOOP
    v_id:=btrim(coalesce(v_item->>'invoiceId',''));
    IF v_id='' OR v_id=ANY(v_seen)
       THEN RAISE EXCEPTION 'Duplicate or missing invoice in recommendation'; END IF;
    v_seen:=array_append(v_seen,v_id);
    IF coalesce(v_item->>'amount','') !~ '^[0-9]+([.][0-9]+)?$'
       THEN RAISE EXCEPTION 'Invalid invoice allocation amount'; END IF;
    v_amount:=(v_item->>'amount')::numeric;
    IF v_amount<=0 OR v_amount<>round(v_amount,v_precision)
       THEN RAISE EXCEPTION 'Invoice amount must use valid currency precision'; END IF;
    SELECT * INTO v_invoice FROM public.invoices WHERE invoice_id=v_id FOR UPDATE;
    IF NOT FOUND OR v_invoice.customer_id<>v_customer
       THEN RAISE EXCEPTION 'Invoice is not assigned to this bank customer'; END IF;
    IF NOT (public.bb_is_admin()
       OR (v_all AND private.bb_ar_has_assigned_location((SELECT c.location_code FROM public.customers c WHERE c.customer_id=v_invoice.customer_id)))
       OR (NOT v_all AND private.bb_ar_has_assigned_location((SELECT c.location_code FROM public.customers c WHERE c.customer_id=v_invoice.customer_id))))
       THEN RAISE EXCEPTION 'Invoice outside authorized A/R scope'; END IF;
    IF v_invoice.outstanding<=0 OR
       lower(btrim(coalesce(v_invoice.payment_method,''))) NOT IN
          ('credit','partially paid in cash','partially paid in bank')
       THEN RAISE EXCEPTION 'Selected invoice is not an active A/R invoice'; END IF;
    IF upper(v_invoice.currency)<>v_currency
       THEN RAISE EXCEPTION 'Registered balance and invoice currencies differ'; END IF;
    IF v_amount>v_invoice.outstanding+0.000001
       THEN RAISE EXCEPTION 'Selected invoice amount exceeds its outstanding balance'; END IF;
    IF EXISTS(SELECT 1 FROM public.ar_request_allocations a
       JOIN public.ar_payment_requests r ON r.request_id=a.request_id
       WHERE a.invoice_id=v_invoice.invoice_id AND lower(coalesce(r.status,''))='processing')
       THEN RAISE EXCEPTION 'Invoice % already has a pending payment request',v_invoice.invoice_no; END IF;
    v_total:=v_total+v_amount;
    v_count:=v_count+1;
  END LOOP;
  IF v_total>v_available+0.000001
  THEN RAISE EXCEPTION 'Receipt balance changed: only % % remains for this customer',round(v_available,v_precision),v_currency; END IF;

  v_request_id:=public.bb_next_prefixed_id('public.ar_payment_requests'::regclass,'request_id','ARR',5);
  INSERT INTO public.ar_payment_requests(
    request_id,request_date,customer_id,customer_name_snapshot,currency,
    request_type,payment_method,bank_payment,bank_reference,transaction_id,note,
    requested_by_staff_id,requested_by_name_snapshot,requested_by_user_id,status)
  VALUES(v_request_id,(now() AT TIME ZONE 'Asia/Phnom_Penh')::date,
    v_customer,v_customer_name,v_currency,'Bank Assistant','Bank',
    v_reg.bank_name,NULL,v_reg.transaction_id,
    'Registered bank recommendation. Received '||v_reg.received_date::text||
      '. '||left(btrim(coalesce(p_payload->>'note','')),300),
    v_staff,v_actor,auth.uid(),'Processing');

  FOR v_item IN SELECT x.value FROM jsonb_array_elements(p_payload->'allocations') x(value)
     ORDER BY x.value->>'invoiceId' LOOP
    v_idx:=v_idx+1;
    INSERT INTO public.ar_request_allocations(
       request_allocation_id,request_id,invoice_id,invoice_no_snapshot,requested_amount,currency)
    SELECT v_request_id||'-'||lpad(v_idx::text,2,'0'),
      v_request_id,i.invoice_id,i.invoice_no,(v_item->>'amount')::numeric,i.currency
    FROM public.invoices i WHERE i.invoice_id=btrim(v_item->>'invoiceId');
  END LOOP;
  RETURN jsonb_build_object('success',true,'requestId',v_request_id,
     'totalAmount',v_total,'invoiceCount',v_count,'currency',v_currency,
     'transactionId',v_reg.transaction_id,'status','Processing');
END;
$function$
;

create or replace function public.bb_customer_balance_refund_save_v1(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_actor uuid:=auth.uid(); v_request uuid; v_old private.bb_customer_balance_refunds%rowtype;
 v_customer text:=btrim(coalesce(p_payload->>'customerId','')); v_name text; v_location text;
 v_salesman text:=btrim(coalesce(p_payload->>'salesmanStaffId',''));
 v_currency text:=upper(btrim(coalesce(p_payload->>'currency','')));
 v_date date:=nullif(p_payload->>'refundDate','')::date;
 v_amount numeric:=nullif(p_payload->>'amount','')::numeric; v_reason text:=btrim(coalesce(p_payload->>'reason',''));
 v_ids text[]; v_id text; v_reg public.bb_verified_bank_transactions%rowtype; v_row record;
 v_available numeric; v_global numeric; v_left numeric; v_take numeric; v_refund text; v_sources jsonb:='[]'::jsonb;
begin
 if v_actor is null or not public.bb_is_admin() or not public.bb_has_module_access('accounts_receivable','edit') then raise exception 'Admin A/R edit permission is required for a confirmed customer balance refund';end if;
 if coalesce(p_payload->>'requestId','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'Unique refund request ID required';end if;
 v_request:=(p_payload->>'requestId')::uuid;
 perform pg_advisory_xact_lock(hashtext('BB_CUSTOMER_REFUND:'||v_request::text));
 select * into v_old from private.bb_customer_balance_refunds where request_id=v_request;
 if found then
  if v_old.created_by<>v_actor or v_old.fingerprint<>md5(p_payload::text) then raise exception 'Refund request ID was already used for different details';end if;
  return jsonb_build_object('success',true,'duplicate',true,'refundId',v_old.refund_id,'amount',v_old.amount,'currency',v_old.currency,'status',v_old.status);
 end if;
 if v_currency not in ('USD','KHR') or v_amount is null or v_amount<=0 or v_amount<>round(v_amount,case when v_currency='KHR' then 0 else 2 end) then raise exception 'Valid positive refund amount and currency required';end if;
 if v_date is null or v_date>(now() at time zone 'Asia/Phnom_Penh')::date or length(v_reason) not between 3 and 1000 then raise exception 'Valid refund date and reason required';end if;
 if coalesce((p_payload->>'cashPaidConfirmed')::boolean,false) is not true then raise exception 'Confirm that the salesman already returned the physical cash';end if;
 select c.customer_name,c.location_code into v_name,v_location from public.customers c where c.customer_id=v_customer and c.active=true for share;
 if not found or not public.bb_has_location_access(v_location) then raise exception 'Customer or location access denied';end if;
 if not exists(select 1 from public.locations l where l.location_code=v_location and l.active=true and l.salesperson_staff_id=v_salesman) then raise exception 'Refund salesman must match the assigned customer location';end if;
 if jsonb_typeof(p_payload->'transactionIds') is distinct from 'array' or jsonb_array_length(p_payload->'transactionIds') not between 1 and 100 then raise exception 'Select 1 to 100 original bank receipts';end if;
 select array_agg(distinct upper(btrim(value)) order by upper(btrim(value))) into v_ids from jsonb_array_elements_text(p_payload->'transactionIds') where btrim(value)<>'';
 if coalesce(cardinality(v_ids),0)<>jsonb_array_length(p_payload->'transactionIds') then raise exception 'Invalid or repeated receipt ID';end if;
 -- Same lock and lock order as registered multi-bank invoice settlement.
 foreach v_id in array v_ids loop
  perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||v_id));
  select * into v_reg from public.bb_verified_bank_transactions where transaction_id=v_id for update;
  if not found or v_reg.status<>'AVAILABLE' or v_reg.currency<>v_currency or coalesce(v_reg.received_date,v_reg.created_at::date)>v_date then raise exception 'Receipt unavailable, wrong currency, or received after refund date: %',v_id;end if;
  if exists(select 1 from public.ar_payment_requests a where upper(btrim(coalesce(a.transaction_id,'')))=v_id and lower(coalesce(a.status,''))='processing') then raise exception 'Receipt has a pending receivable request: %',v_id;end if;
  if exists(select 1 from private.bb_ar_consolidated_request_sources s join public.ar_payment_requests q on q.request_id=s.request_id where s.transaction_id=v_id and lower(q.status)='processing') then raise exception 'Receipt has a pending consolidated receivable request: %',v_id;end if;
  select remaining_amount into v_available from public.bb_bank_balance_snapshot where transaction_id=v_id and customer_id=v_customer and status='AVAILABLE';
  if not found or v_available<=0 then raise exception 'No available customer balance for receipt %',v_id;end if;
 end loop;
 select coalesce(sum(remaining_amount),0) into v_available from public.bb_bank_balance_snapshot where transaction_id=any(v_ids) and customer_id=v_customer and status='AVAILABLE' and currency=v_currency;
 if v_amount>v_available then raise exception 'Refund exceeds selected available customer balance: % %',v_available,v_currency;end if;
 v_refund:=public.bb_next_prefixed_id('private.bb_customer_balance_refunds'::regclass,'refund_id','CBR',6);
 insert into private.bb_customer_balance_refunds(refund_id,request_id,fingerprint,customer_id,customer_name,salesman_staff_id,location_code,refund_date,currency,amount,reason,created_by)
 values(v_refund,v_request,md5(p_payload::text),v_customer,coalesce(v_name,v_customer),v_salesman,v_location,v_date,v_currency,v_amount,v_reason,v_actor);
 v_left:=v_amount;
 for v_row in select s.transaction_id,s.remaining_amount from public.bb_bank_balance_snapshot s where s.transaction_id=any(v_ids) and s.customer_id=v_customer and s.status='AVAILABLE' order by s.received_date,s.transaction_id loop
  exit when v_left=0;
  select t.amount-coalesce((select sum(a.applied_bank_amount) from public.bb_bank_balance_allocations a where a.transaction_id=t.transaction_id and a.reversed_at is null),0) into v_global from public.bb_verified_bank_transactions t where t.transaction_id=v_row.transaction_id;
  v_take:=least(v_left,v_row.remaining_amount,v_global);
  if v_take<=0 then raise exception 'Receipt has inconsistent remaining balance';end if;
  insert into public.bb_bank_balance_allocations(transaction_id,payment_id,payment_source,applied_bank_amount,applied_invoice_amount,invoice_currency)
  values(v_row.transaction_id,v_refund,'REFUND',v_take,v_take,v_currency);
  if v_global=v_take then update public.bb_verified_bank_transactions set status='USED',used_at=coalesce(used_at,now()) where transaction_id=v_row.transaction_id;end if;
  v_sources:=v_sources||jsonb_build_array(jsonb_build_object('transactionId',v_row.transaction_id,'amount',v_take));
  v_left:=v_left-v_take;
 end loop;
 if v_left<>0 then raise exception 'Refund source amounts do not reconcile';end if;
 return jsonb_build_object('success',true,'refundId',v_refund,'amount',v_amount,'currency',v_currency,'status','AVAILABLE','sources',v_sources);
end;$$;;


-- Source: development/mobile-cash-deductions.sql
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
    into v_expense_count,v_expense_usd,v_expense_khr
    from private.bb_salesman_expense_deductions d
    join public.expenses e on e.expense_id=d.expense_id
    where d.expense_id=any(v_expense_ids) and d.status='AVAILABLE' and d.salesman_staff_id=v_sales_staff and d.location_code=v_location
      and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date;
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
    if v_expense_usd+v_customer_refund_usd+v_existing_refund_usd>v_gross_usd or v_expense_khr+v_customer_refund_khr+v_existing_refund_khr>v_gross_khr then raise exception 'Deductions cannot exceed selected sale cash in the same currency';end if;
    if v_expense_khr+v_customer_refund_khr>0 and v_closing_rate<=0 then raise exception 'Closing exchange rate required for KHR deductions';end if;
    v_expense_equiv:=v_expense_usd+case when v_expense_khr>0 then v_expense_khr/v_closing_rate else 0 end;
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
    insert into private.bb_salesman_expense_close_snapshots(close_id,expense_id,description,expense_date,currency,amount)
    select v_close_id,d.expense_id,d.description,d.expense_date,d.currency,d.amount from private.bb_salesman_expense_deductions d where d.close_id=v_close_id and d.status='CLAIMED';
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
CREATE OR REPLACE FUNCTION public.bb_dcc_mobile_invoice_list()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_rows jsonb;
begin
  if not public.bb_dcc_mobile_has_access('view') then
    raise exception 'Daily Cash Collection access denied';
  end if;

  select coalesce(jsonb_agg(row_json order by invoice_date desc, invoice_no desc),'[]'::jsonb)
  into v_rows
  from (
    select i.invoice_date,i.invoice_no,
      jsonb_build_object(
        'invoiceId',i.invoice_id,
        'invoiceNo',i.invoice_no,
        'invoiceDate',i.invoice_date::text,
        'customerId',coalesce(i.customer_id,''),
        'customer',coalesce(i.customer_name_snapshot,''),
        'phone',coalesce(c.phone,''),
        'address',coalesce(c.address,''),
        'locationCode',coalesce(i.location_code,c.location_code,''),
        'salespersonStaffId',coalesce(i.salesperson_staff_id,''),
        'salesperson',coalesce(i.salesperson_name_snapshot,''),
        'paymentMethod',coalesce(i.payment_method,''),
        'currency',cp.cash_currency,
        'exchangeRate',case when cp.cash_exchange_rate>0 then cp.cash_exchange_rate else i.exchange_rate end,
        'subtotal',coalesce(i.subtotal,0),
        'discount',coalesce(i.discount,0),
        'grandTotal',coalesce(i.grand_total,0),
        'amountPaid',cp.cash_amount,
        'outstanding',coalesce(i.outstanding,0),
        'status',coalesce(i.status,''),
        'invoiceType',case when coalesce(i.outstanding,0)>0 then 'Credit' else 'Paid' end,
        'dueDate',coalesce(i.due_date::text,''),
        'bankPayment',coalesce(i.bank_payment,''),
        'bankReference',coalesce(i.bank_reference,''),
        'batchNumber',coalesce(i.batch_number,''),
        'shippingTo',coalesce(i.shipping_to_legacy,''),
        'note',coalesce(i.note,'')
      ) row_json
    from public.invoices i
    join lateral (select sum(p.amount) cash_amount,upper(max(p.currency)) cash_currency,max(p.exchange_rate) cash_exchange_rate from public.payments p where p.invoice_id=i.invoice_id and lower(trim(p.payment_method))='cash' and lower(trim(p.payment_source))='invoice' and p.amount>0 and upper(p.currency) in ('USD','KHR')) cp on cp.cash_amount>0
    left join public.customers c on c.customer_id=i.customer_id
    where lower(trim(coalesce(i.payment_method,'')))='cash'
      and coalesce(i.amount_paid,0)>0
      and upper(coalesce(i.currency,'USD')) in ('USD','KHR')
  ) q;

  return jsonb_build_object(
    'success',true,
    'revision',public.bb_dcc_mobile_revision(),
    'invoices',v_rows,
    'access',public.bb_dcc_mobile_access_profile()
  );
end;
$function$
;
create or replace function public.bb_salesman_mobile_deductions_available_v1(p_salesman text,p_location text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_dcc_mobile_has_access('create') then raise exception 'Mobile Cash Collection create access denied';end if;
 if not exists(select 1 from public.invoices i where i.salesperson_staff_id=p_salesman and i.location_code=p_location and lower(trim(coalesce(i.payment_method,'')))='cash' and i.amount_paid>0) then raise exception 'No eligible salesman cash location';end if;
 return jsonb_build_object(
 'invoiceRefunds',coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'invoiceNo',i.invoice_no,'amountUSD',d.amount_usd) order by d.created_at,d.refund_id) from public.bb_salesman_refund_deductions d join public.invoices i on i.invoice_id=d.invoice_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb),
 'expenses',coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_deductions d join public.expenses e on e.expense_id=d.expense_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location and e.status='PAID' and e.payment_method='Salesman Daily Sale Cash Collection' and e.amount=d.amount and e.currency=d.currency and e.expense_date=d.expense_date),'[]'::jsonb),
 'customerRefunds',coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refunds d where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb));
end;$$;
revoke all on function public.bb_salesman_mobile_deductions_available_v1(text,text) from public,anon;
grant execute on function public.bb_salesman_mobile_deductions_available_v1(text,text) to authenticated;
revoke all on function public.bb_dcc_mobile_create_request(jsonb), public.bb_dcc_mobile_invoice_list() from public,anon;
grant execute on function public.bb_dcc_mobile_create_request(jsonb), public.bb_dcc_mobile_invoice_list() to authenticated;


-- Source: development/salesman-deductions-integrity-guards.sql
-- Require an actual deduction record for every salesman-funded expense.
-- Deferred checks let the existing atomic create function insert its expense first.
create or replace function private.bb_salesman_expense_integrity_v1()
returns trigger language plpgsql security definer set search_path='' as $$
declare v_id text; e public.expenses%rowtype; d private.bb_salesman_expense_deductions%rowtype;
begin
 v_id:=case when tg_op='DELETE' then old.expense_id else new.expense_id end;
 select * into e from public.expenses where expense_id=v_id;
 select * into d from private.bb_salesman_expense_deductions where expense_id=v_id;
 if e.expense_id is not null and lower(btrim(coalesce(e.payment_method,'')))='salesman daily sale cash collection' then
  if d.expense_id is null or e.status<>'PAID' or e.amount is distinct from d.amount or e.currency is distinct from d.currency or e.expense_date is distinct from d.expense_date or e.paid_amount is distinct from e.amount or e.balance<>0 then raise exception 'Salesman cash expense must match a registered deduction';end if;
 elsif d.expense_id is not null then raise exception 'Registered salesman cash expense requires an authorized reversal';end if;
 return null;
end;$$;
revoke all on function private.bb_salesman_expense_integrity_v1() from public,anon,authenticated;
create constraint trigger bb_salesman_expense_integrity after insert or update or delete on public.expenses deferrable initially deferred for each row execute function private.bb_salesman_expense_integrity_v1();
create constraint trigger bb_salesman_expense_link_integrity after insert or update or delete on private.bb_salesman_expense_deductions deferrable initially deferred for each row execute function private.bb_salesman_expense_integrity_v1();

create or replace function private.bb_salesman_expense_protect_v1()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 if exists(select 1 from private.bb_salesman_expense_deductions where expense_id=old.expense_id) then
  if tg_op='DELETE' then raise exception 'Salesman cash expense requires an authorized reversal';end if;
  if (to_jsonb(new)-'updated_at') is distinct from (to_jsonb(old)-'updated_at') then raise exception 'Salesman cash expense is linked to cash settlement; use an authorized reversal';end if;
 end if;
 return case when tg_op='DELETE' then old else new end;
end;$$;
revoke all on function private.bb_salesman_expense_protect_v1() from public,anon,authenticated;
create trigger bb_salesman_expense_protect before update or delete on public.expenses for each row execute function private.bb_salesman_expense_protect_v1();

-- Do not let the single-payment reversal route partially reverse an approved multi-source request.
create or replace function private.bb_consolidated_ar_payment_protect_v1()
returns trigger language plpgsql security definer set search_path='' as $$
begin
 if exists(select 1 from private.bb_ar_consolidated_request_sources where payment_id=old.payment_id) then
  if tg_op='DELETE' then raise exception 'Consolidated A/R payment requires a complete authorized request reversal';end if;
  if (to_jsonb(new)-'updated_at') is distinct from (to_jsonb(old)-'updated_at') then raise exception 'Consolidated A/R payment requires a complete authorized request reversal';end if;
 end if;
 return case when tg_op='DELETE' then old else new end;
end;$$;
revoke all on function private.bb_consolidated_ar_payment_protect_v1() from public,anon,authenticated;
create trigger bb_consolidated_ar_payment_protect before update or delete on public.payments for each row execute function private.bb_consolidated_ar_payment_protect_v1();


-- Source: development/mobile-closing-receipt-access.sql
CREATE OR REPLACE FUNCTION public.bb_customer_balance_refund_close_details_v1(p_close_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not ((public.bb_has_module_access('daily_cash_collection','view') or public.bb_dcc_mobile_has_access('view')) or public.bb_has_module_access('admin_work','approve')) or not exists(select 1 from public.daily_cash_closes c where c.close_id=p_close_id and (c.requested_by_user_id=auth.uid() or public.bb_is_admin())) then raise exception 'Receipt access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount,'sources',d.sources) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refund_close_snapshots d where d.close_id=p_close_id),'[]'::jsonb);
end;$function$
;
CREATE OR REPLACE FUNCTION public.bb_dcc_closing_receipts_v1(p_receipt_id text DEFAULT ''::text, p_query text DEFAULT ''::text, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_count int;
begin
 if auth.uid() is null or not public.bb_is_active_user() or not (public.bb_has_module_access('daily_cash_collection','view') or public.bb_dcc_mobile_has_access('view')) then raise exception 'Daily Cash Collection access denied'; end if;
 if length(coalesce(p_query,''))>160 or length(coalesce(p_receipt_id,''))>100 or p_offset is null or p_offset<0 then raise exception 'Invalid receipt query'; end if;
 with combined as materialized (
  select s.request_id,s.actor_staff_id,s.created_at,s.result,s.result->'sales'->>'closeId' close_id
  from public.bb_salesman_combined_cash_submissions s
  where s.actor_user_id=auth.uid() or public.bb_is_admin()
 ), receipt_ids as (
  select coalesce(nullif(c.close_id,''),'CC-'||c.request_id::text) receipt_id,c.close_id,c.request_id,c.created_at submitted_at,c.actor_staff_id,c.result
  from combined c
  union all
  select d.close_id,d.close_id,null::uuid,d.close_date,d.requested_by_staff_id,null::jsonb
  from public.daily_cash_closes d
  where (d.requested_by_user_id=auth.uid() or public.bb_is_admin())
  and not exists(select 1 from public.bb_salesman_combined_cash_submissions s where s.result->'sales'->>'closeId'=d.close_id)
 ), eligible as (
  select r.*,d.requested_by_name_snapshot,d.close_method,d.status sales_status,d.actual_cash_usd,d.actual_cash_khr,d.closing_exchange_rate,d.salesman_refund_deduction_usd,d.bank_deposit_usd,d.expected_usd,
   coalesce(sales.salesman,'Not recorded') salesman,coalesce(sales.location,r.result->>'locationCode','') location,
   coalesce(ar.statuses,'') ar_status,coalesce(ar.requested_by,'') ar_requested_by,
   coalesce((r.result->>'arAmountUSD')::numeric,0) ar_usd,coalesce((r.result->>'arAmountKHR')::numeric,0) ar_khr
  from receipt_ids r left join public.daily_cash_closes d on d.close_id=r.close_id
  left join lateral (
    select min(ci.salesperson_name_snapshot) salesman,min(ci.location_code) location from public.daily_cash_close_invoices ci where ci.close_id=r.close_id
  ) sales on true
  left join lateral (
    select string_agg(distinct coalesce(a.status,'Unknown'),', ' order by coalesce(a.status,'Unknown')) statuses,min(a.requested_by_name_snapshot) requested_by
    from jsonb_array_elements(coalesce(r.result->'receivables','[]'::jsonb)) q
    join public.ar_payment_requests a on a.request_id=q->>'requestId'
  ) ar on true
  where coalesce(p_receipt_id,'')='' or r.receipt_id=p_receipt_id
 ), page as (
  select * from eligible e where coalesce(trim(p_query),'')='' or position(lower(trim(p_query)) in lower(concat_ws(' ',e.receipt_id,e.salesman,e.location,e.requested_by_name_snapshot,e.ar_requested_by,e.submitted_at::date::text)))>0
  order by submitted_at desc nulls last,receipt_id desc offset p_offset limit 51
 ), numbered as (select *,row_number() over(order by submitted_at desc nulls last,receipt_id desc) rn from page)
 select coalesce(jsonb_agg(
  jsonb_build_object('receiptId',n.receipt_id,'submittedAt',n.submitted_at,'salesman',n.salesman,'location',n.location,
   'submittedBy',coalesce(nullif(n.requested_by_name_snapshot,''),nullif(n.ar_requested_by,''),n.actor_staff_id,''),
   'method',coalesce(n.close_method,'Old A/R cash'),'salesStatus',coalesce(n.sales_status,''),'arStatus',n.ar_status,
   'cashCounted',n.close_id is not null,'salesCashUSD',coalesce(n.actual_cash_usd,0),'salesCashKHR',coalesce(n.actual_cash_khr,0),
   'arUSD',n.ar_usd,'arKHR',n.ar_khr,'totalUSD',coalesce(n.actual_cash_usd,0)+n.ar_usd,'totalKHR',coalesce(n.actual_cash_khr,0)+n.ar_khr,
   'closingRate',coalesce(n.closing_exchange_rate,0),'refundUSD',coalesce(n.salesman_refund_deduction_usd,0),'bankDepositUSD',coalesce(n.bank_deposit_usd,0),
   'salesLines',case when coalesce(p_receipt_id,'')<>'' then coalesce((select jsonb_agg(jsonb_build_object('invoiceId',ci.invoice_id,'invoiceNo',ci.invoice_no_snapshot,'date',ci.invoice_date,'customer',ci.customer_name_snapshot,'currency',ci.invoice_currency,'amount',ci.invoice_cash_amount) order by ci.invoice_date,ci.invoice_no_snapshot,ci.invoice_id) from public.daily_cash_close_invoices ci where ci.close_id=n.close_id),'[]'::jsonb) else null end,
   'arLines',case when coalesce(p_receipt_id,'')<>'' then coalesce((select jsonb_agg(jsonb_build_object('invoiceId',aa.invoice_id,'invoiceNo',aa.invoice_no_snapshot,'date',ar.request_date,'requestId',ar.request_id,'status',ar.status,'customer',coalesce(snap.customers->aa.invoice_id->>'customer',case when ar.customer_id is not null then ar.customer_name_snapshot else 'Not captured in original receipt' end),'currency',aa.currency,'amount',aa.requested_amount) order by aa.invoice_no_snapshot,aa.invoice_id) from jsonb_array_elements(coalesce(n.result->'receivables','[]'::jsonb)) q join public.ar_payment_requests ar on ar.request_id=q->>'requestId' join public.ar_request_allocations aa on aa.request_id=ar.request_id left join private.bb_dcc_receipt_ar_snapshots_v1 snap on snap.request_id=n.request_id),'[]'::jsonb) else null end
  ) order by rn) filter(where rn<=50),'[]'::jsonb),count(*) into v,v_count from numbered n;
 return jsonb_build_object('success',true,'receipts',v,'hasMore',v_count>50);
end; $function$
;
CREATE OR REPLACE FUNCTION public.bb_salesman_expense_close_details_v1(p_close_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not ((public.bb_has_module_access('daily_cash_collection','view') or public.bb_dcc_mobile_has_access('view')) or public.bb_has_module_access('admin_work','approve')) or not exists(select 1 from public.daily_cash_closes c where c.close_id=p_close_id and (c.requested_by_user_id=auth.uid() or public.bb_is_admin())) then raise exception 'Receipt access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount,'status',c.status) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_close_snapshots d join public.daily_cash_closes c on c.close_id=d.close_id where d.close_id=p_close_id),'[]'::jsonb);
end;$function$
;


-- Source: development/mobile-combined-receipt-submit.sql
CREATE OR REPLACE FUNCTION public.bb_dcc_combined_receipt_submit_v2(p_payload jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v jsonb; v_id uuid;
begin
 if auth.uid() is null or not public.bb_is_active_user() then raise exception 'Signed-in active BIG BROTHER staff required'; end if;
 if coalesce(p_payload->>'sourceMode','desktop') not in ('desktop','mobile') then raise exception 'Invalid receipt submission mode'; end if;
 v:=public.bb_dcc_combined_cash_request_v1(p_payload);
 if coalesce((v->>'success')::boolean,false) and not coalesce((v->>'duplicate')::boolean,false) then
   v_id:=(v->>'requestId')::uuid;
   insert into private.bb_dcc_receipt_ar_snapshots_v1(request_id,customers)
   select v_id,coalesce(jsonb_object_agg(i.invoice_id,jsonb_build_object('customer',i.customer_name_snapshot,'location',c.location_code)),'{}'::jsonb)
   from jsonb_array_elements(coalesce(p_payload->'arEntries','[]'::jsonb)) e
   join public.invoices i on i.invoice_id=e->>'invoiceId'
   left join public.customers c on c.customer_id=i.customer_id
   on conflict(request_id) do nothing;
 end if;
 return v;
end; $function$
;


-- Source: development/unsettled-customer-refund-correction.sql
-- Correct an unsettled refund only after the physical cash is confirmed restored.
alter table private.bb_customer_balance_refunds drop constraint bb_customer_balance_refunds_status_check,drop constraint bb_customer_balance_refunds_check1;
alter table private.bb_customer_balance_refunds add constraint bb_customer_balance_refunds_status_check check(status in ('AVAILABLE','CLAIMED','USED','REVERSED')),add constraint bb_customer_balance_refunds_check1 check((status in ('AVAILABLE','REVERSED') and close_id is null) or (status in ('CLAIMED','USED') and close_id is not null));
create table private.bb_customer_balance_refund_reversals(
 refund_id text primary key references private.bb_customer_balance_refunds(refund_id) on delete restrict,
 reason text not null check(length(btrim(reason)) between 3 and 1000),
 reversed_by uuid not null,
 reversed_at timestamptz not null default now(),
 sources jsonb not null,
 cash_restoration_confirmed boolean not null check(cash_restoration_confirmed)
);
alter table private.bb_customer_balance_refund_reversals enable row level security;
revoke all on private.bb_customer_balance_refund_reversals from public,anon,authenticated;

create or replace function public.bb_customer_balance_refund_reverse_v1(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_actor uuid:=auth.uid();v_id text:=btrim(coalesce(p_payload->>'refundId',''));v_reason text:=btrim(coalesce(p_payload->>'reason',''));
 d private.bb_customer_balance_refunds%rowtype; a record;v_tx public.bb_verified_bank_transactions%rowtype;
 v_total numeric;v_remaining numeric;v_sources jsonb;v_payment text;v_used_at timestamptz;
begin
 if v_actor is null or not public.bb_is_active_user() or not public.bb_is_admin() or not public.bb_has_module_access('accounts_receivable','edit') then raise exception 'Admin A/R edit permission required';end if;
 if length(v_reason) not between 3 and 1000 or coalesce(p_payload->>'cashRestoredConfirmed','false')<>'true' then raise exception 'Reason and physical cash restoration confirmation are required';end if;
 select * into d from private.bb_customer_balance_refunds where refund_id=v_id for update;
 if not found or not public.bb_has_location_access(d.location_code) then raise exception 'Refund not found or access denied';end if;
 if d.status='REVERSED' then return jsonb_build_object('success',true,'duplicate',true,'refundId',v_id,'status','REVERSED');end if;
 if d.status<>'AVAILABLE' or d.close_id is not null then raise exception 'Refund is pending or settled; an unsettled refund correction is not allowed';end if;
 -- Preserve the bank lock order used by invoice and receivable posting.
 for a in select distinct transaction_id from public.bb_bank_balance_allocations where payment_source='REFUND' and payment_id=v_id and reversed_at is null order by transaction_id loop
  perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||a.transaction_id));
  select * into v_tx from public.bb_verified_bank_transactions where transaction_id=a.transaction_id for update;
  if not found or v_tx.status not in ('AVAILABLE','USED') or v_tx.currency<>d.currency then raise exception 'Original bank receipt changed';end if;
  if exists(select 1 from public.ar_payment_requests q where q.transaction_id=a.transaction_id and lower(q.status)='processing') or exists(select 1 from private.bb_ar_consolidated_request_sources s join public.ar_payment_requests q on q.request_id=s.request_id where s.transaction_id=a.transaction_id and lower(q.status)='processing') then raise exception 'Original receipt has a pending A/R request';end if;
 end loop;
 select coalesce(sum(applied_bank_amount),0),coalesce(jsonb_agg(jsonb_build_object('transactionId',transaction_id,'amount',applied_bank_amount) order by transaction_id),'[]'::jsonb)
 into v_total,v_sources from public.bb_bank_balance_allocations where payment_source='REFUND' and payment_id=v_id and reversed_at is null;
 if v_total<>d.amount then raise exception 'Original refund allocations do not reconcile';end if;
 insert into private.bb_customer_balance_refund_reversals(refund_id,reason,reversed_by,sources,cash_restoration_confirmed) values(v_id,v_reason,v_actor,v_sources,true);
 update public.bb_bank_balance_allocations set reversed_at=now() where payment_source='REFUND' and payment_id=v_id and reversed_at is null;
 for a in select distinct transaction_id from public.bb_bank_balance_allocations where payment_source='REFUND' and payment_id=v_id order by transaction_id loop
  select t.amount-coalesce((select sum(x.applied_bank_amount) from public.bb_bank_balance_allocations x where x.transaction_id=t.transaction_id and x.reversed_at is null),0) into v_remaining from public.bb_verified_bank_transactions t where t.transaction_id=a.transaction_id;
  if v_remaining<=0 then raise exception 'Restored bank receipt has no available value';end if;
  -- Match the existing AVAILABLE receipt convention: used markers only represent fully used receipts.
  update public.bb_verified_bank_transactions set status='AVAILABLE',used_at=null,used_payment_id=null where transaction_id=a.transaction_id;
 end loop;
 update private.bb_customer_balance_refunds set status='REVERSED',updated_at=now() where refund_id=v_id;
 return jsonb_build_object('success',true,'refundId',v_id,'status','REVERSED','restoredAmount',d.amount,'currency',d.currency,'sources',v_sources);
end;$$;
revoke all on function public.bb_customer_balance_refund_reverse_v1(jsonb) from public,anon;
grant execute on function public.bb_customer_balance_refund_reverse_v1(jsonb) to authenticated;

create or replace function public.bb_customer_balance_refund_history_v1(p_query text default '')
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_is_admin() or not public.bb_has_module_access('accounts_receivable','view') then raise exception 'Admin A/R view permission required';end if;
 return coalesce((select jsonb_agg(to_jsonb(h) order by h."createdAt" desc,h."refundId" desc) from (
 select d.refund_id "refundId",d.customer_id "customerId",d.customer_name "customer",d.salesman_staff_id "salesmanStaffId",d.location_code "locationCode",d.refund_date "date",d.currency,d.amount,d.status,d.close_id "closeId",d.reason,d.created_at "createdAt",r.reason "reversalReason",r.reversed_at "reversedAt",
 coalesce((select jsonb_agg(jsonb_build_object('transactionId',a.transaction_id,'amount',a.applied_bank_amount,'reversedAt',a.reversed_at) order by a.transaction_id) from public.bb_bank_balance_allocations a where a.payment_id=d.refund_id and a.payment_source='REFUND'),'[]'::jsonb) sources,
 (d.status='AVAILABLE' and d.close_id is null and public.bb_has_module_access('accounts_receivable','edit')) "canReverse"
 from private.bb_customer_balance_refunds d left join private.bb_customer_balance_refund_reversals r on r.refund_id=d.refund_id
 where public.bb_has_location_access(d.location_code) and (btrim(coalesce(p_query,''))='' or strpos(lower(d.refund_id||' '||d.customer_name||' '||d.customer_id||' '||d.location_code),lower(btrim(p_query)))>0)
 order by d.created_at desc,d.refund_id desc limit 100
 ) h),'[]'::jsonb);
end;$$;
revoke all on function public.bb_customer_balance_refund_history_v1(text) from public,anon;
grant execute on function public.bb_customer_balance_refund_history_v1(text) to authenticated;

do $release_postflight$
declare t text; o oid;
begin
  foreach t in array array['bb_ar_consolidated_request_sources','bb_customer_balance_group_sources','bb_customer_balance_groups','bb_customer_balance_refund_close_snapshots','bb_customer_balance_refund_reversals','bb_customer_balance_refunds','bb_salesman_expense_close_snapshots','bb_salesman_expense_deductions'] loop
    o:=to_regclass('private.'||t);
    if o is null or not exists(select 1 from pg_class where oid=o and relrowsecurity) or has_table_privilege('anon',o,'SELECT,INSERT,UPDATE,DELETE') or has_table_privilege('authenticated',o,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'Accounting table protection failed: %',t; end if;
  end loop;
  if to_regprocedure('public.bb_customer_balance_refund_reverse_v1(jsonb)') is null or to_regprocedure('public.bb_salesman_mobile_deductions_available_v1(text,text)') is null then raise exception 'Expected accounting RPC missing'; end if;
end
$release_postflight$;
commit;
