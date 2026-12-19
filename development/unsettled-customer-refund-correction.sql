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
