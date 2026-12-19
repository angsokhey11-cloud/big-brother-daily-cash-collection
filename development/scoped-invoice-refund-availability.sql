create or replace function public.bb_salesman_invoice_refunds_for_close_v1(p_salesman text,p_location text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','create') or not public.bb_has_location_access(p_location) then raise exception 'Cash collection access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'invoiceNo',i.invoice_no,'amountUSD',d.amount_usd) order by d.created_at,d.refund_id) from public.bb_salesman_refund_deductions d join public.invoices i on i.invoice_id=d.invoice_id where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb);
end;$$;
revoke all on function public.bb_salesman_invoice_refunds_for_close_v1(text,text) from public,anon;
grant execute on function public.bb_salesman_invoice_refunds_for_close_v1(text,text) to authenticated;
