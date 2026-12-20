create or replace function public.bb_admin_salesman_refund_overview_v1()
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_is_admin() then raise exception 'Active Admin only';end if;
 return jsonb_build_object('success',true,
 'rows',coalesce((
 select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'invoiceNo',i.invoice_no,'customerId',i.customer_id,'customer',coalesce(u.customer_name,i.customer_id),'salesmanStaffId',d.salesman_staff_id,'locationCode',d.location_code,'amountUSD',d.amount_usd,'currency',coalesce(r.currency,'USD'),'amount',coalesce(r.amount,d.amount_usd),'date',coalesce(r.refund_date,(d.created_at at time zone 'Asia/Phnom_Penh')::date),'status',d.status,'closeId',d.close_id,'closeStatus',c.status,'grossCollectionUSD',c.gross_expected_usd,'refundCollectionUSD',c.salesman_refund_deduction_usd,'netExpectedUSD',c.expected_usd,'createdAt',d.created_at) order by d.created_at desc,d.refund_id)
 from public.bb_salesman_refund_deductions d
 join public.invoices i on i.invoice_id=d.invoice_id
 left join public.bb_invoice_direct_refunds r on r.refund_id=d.refund_id
 left join public.customers u on u.customer_id=i.customer_id
 left join public.daily_cash_closes c on c.close_id=d.close_id
 where public.bb_has_location_access(d.location_code)
 ),'[]'::jsonb),
 'customerRefunds',coalesce((
 select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customerId',d.customer_id,'customer',d.customer_name,'salesmanStaffId',d.salesman_staff_id,'locationCode',d.location_code,'currency',d.currency,'amount',d.amount,'date',d.refund_date,'status',d.status,'closeId',d.close_id,'closeStatus',c.status,'grossCollectionUSD',c.gross_expected_usd,'refundCollectionUSD',c.customer_balance_refund_usd,'netExpectedUSD',c.expected_usd,'createdAt',d.created_at) order by d.created_at desc,d.refund_id)
 from private.bb_customer_balance_refunds d left join public.daily_cash_closes c on c.close_id=d.close_id
 where public.bb_has_location_access(d.location_code)
 ),'[]'::jsonb),
 'expenses',coalesce((
 select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'salesmanStaffId',d.salesman_staff_id,'locationCode',d.location_code,'currency',d.currency,'amount',d.amount,'date',d.expense_date,'status',d.status,'closeId',d.close_id,'closeStatus',c.status,'grossCollectionUSD',c.gross_expected_usd,'refundCollectionUSD',c.salesman_expense_deduction_usd,'netExpectedUSD',c.expected_usd,'createdAt',d.created_at) order by d.created_at desc,d.expense_id)
 from private.bb_salesman_expense_deductions d left join public.daily_cash_closes c on c.close_id=d.close_id
 where public.bb_has_location_access(d.location_code)
 ),'[]'::jsonb));
end;$$;
revoke all on function public.bb_admin_salesman_refund_overview_v1() from public,anon;
grant execute on function public.bb_admin_salesman_refund_overview_v1() to authenticated;
