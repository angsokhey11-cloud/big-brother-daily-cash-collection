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
