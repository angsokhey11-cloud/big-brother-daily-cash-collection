-- Closing receipt history is derived from the original successful submissions.
-- No second financial transaction, payment, ledger entry or approval is created.
begin;
create table if not exists private.bb_dcc_receipt_ar_snapshots_v1 (
 request_id uuid primary key references public.bb_salesman_combined_cash_submissions(request_id),
 customers jsonb not null
);
alter table private.bb_dcc_receipt_ar_snapshots_v1 enable row level security;
revoke all on table private.bb_dcc_receipt_ar_snapshots_v1 from public,anon,authenticated;

-- Capture the customer labels for new desktop combined receipts in the SAME
-- transaction as the existing protected, idempotent submission. Never rewrite a snapshot.
create or replace function public.bb_dcc_combined_receipt_submit_v2(p_payload jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v jsonb; v_id uuid;
begin
 if auth.uid() is null or not public.bb_is_active_user() then raise exception 'Signed-in active BIG BROTHER staff required'; end if;
 if coalesce(p_payload->>'sourceMode','desktop')<>'desktop' then raise exception 'Desktop receipt submission required'; end if;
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
end; $$;
revoke all on function public.bb_dcc_combined_receipt_submit_v2(jsonb) from public,anon;
grant execute on function public.bb_dcc_combined_receipt_submit_v2(jsonb) to authenticated;

create or replace function public.bb_dcc_closing_receipts_v1(p_receipt_id text default '',p_query text default '',p_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare v jsonb; v_count int;
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','view') then raise exception 'Daily Cash Collection access denied'; end if;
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
end; $$;
revoke all on function public.bb_dcc_closing_receipts_v1(text,text,integer) from public,anon;
grant execute on function public.bb_dcc_closing_receipts_v1(text,text,integer) to authenticated;
commit;
