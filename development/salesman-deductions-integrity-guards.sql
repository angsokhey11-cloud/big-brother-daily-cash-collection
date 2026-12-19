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
