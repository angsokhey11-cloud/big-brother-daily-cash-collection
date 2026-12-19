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
