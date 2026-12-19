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
