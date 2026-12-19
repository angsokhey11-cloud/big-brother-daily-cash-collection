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
