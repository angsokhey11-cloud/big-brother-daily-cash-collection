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
