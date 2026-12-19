-- Candidate V2: customer wallet refunds paid from salesman collections.
-- Uses existing bank allocation ledger with explicit REFUND source, never creates a fake invoice payment.
create table private.bb_customer_balance_refunds(
 refund_id text primary key,
 request_id uuid not null unique,fingerprint text not null,
 customer_id text not null references public.customers(customer_id),
 customer_name text not null,
 salesman_staff_id text not null references public.staff(staff_id),
 location_code text not null references public.locations(location_code),
 refund_date date not null,currency text not null check(currency in ('USD','KHR')),
 amount numeric not null check(amount>0 and amount=round(amount,case when currency='KHR' then 0 else 2 end)),
 reason text not null,created_by uuid not null,created_at timestamptz not null default now(),updated_at timestamptz not null default now(),
 status text not null default 'AVAILABLE' check(status in ('AVAILABLE','CLAIMED','USED')),
 close_id text references public.daily_cash_closes(close_id) on delete restrict,
 check((status='AVAILABLE' and close_id is null) or (status in ('CLAIMED','USED') and close_id is not null))
);
alter table private.bb_customer_balance_refunds enable row level security;
revoke all on private.bb_customer_balance_refunds from public,anon,authenticated;
create index bb_customer_refunds_available_idx on private.bb_customer_balance_refunds(salesman_staff_id,location_code,refund_date) where status='AVAILABLE';
create index bb_customer_refunds_close_idx on private.bb_customer_balance_refunds(close_id) where close_id is not null;
create table private.bb_customer_balance_refund_close_snapshots(
 close_id text not null references public.daily_cash_closes(close_id) on delete restrict,
 refund_id text not null references private.bb_customer_balance_refunds(refund_id) on delete restrict,
 customer_name text not null,refund_date date not null,currency text not null check(currency in ('USD','KHR')),amount numeric not null check(amount>0),sources jsonb not null,
 primary key(close_id,refund_id)
);
alter table private.bb_customer_balance_refund_close_snapshots enable row level security;
revoke all on private.bb_customer_balance_refund_close_snapshots from public,anon,authenticated;
alter table public.bb_bank_balance_allocations drop constraint bb_bank_balance_allocations_payment_source_check;
alter table public.bb_bank_balance_allocations add constraint bb_bank_balance_allocations_payment_source_check check(payment_source in ('INVOICE','AR','REFUND'));
alter table public.daily_cash_closes add column customer_balance_refund_usd numeric not null default 0 check(customer_balance_refund_usd>=0),
 add column customer_balance_refund_cash_usd numeric not null default 0 check(customer_balance_refund_cash_usd>=0),
 add column customer_balance_refund_cash_khr numeric not null default 0 check(customer_balance_refund_cash_khr>=0);
create or replace view public.bb_bank_balance_snapshot as  WITH entitlements AS (
         SELECT t_1.transaction_id,
            t_1.customer_id,
            t_1.amount AS share_amount
           FROM bb_verified_bank_transactions t_1
          WHERE NOT (EXISTS ( SELECT 1
                   FROM bb_bank_outlet_shares s_1
                  WHERE s_1.transaction_id = t_1.transaction_id))
        UNION ALL
         SELECT s_1.transaction_id,
            s_1.customer_id,
            s_1.allocated_amount
           FROM bb_bank_outlet_shares s_1
        ), spent AS (
         SELECT a.transaction_id,
            COALESCE(cr.customer_id, p.customer_id, t_1.customer_id) AS customer_id,
            COALESCE(sum(a.applied_bank_amount), 0::numeric) AS spent
           FROM bb_bank_balance_allocations a
             JOIN bb_verified_bank_transactions t_1 ON t_1.transaction_id = a.transaction_id
             LEFT JOIN payments p ON p.payment_id = a.payment_id
             LEFT JOIN private.bb_customer_balance_refunds cr ON a.payment_source='REFUND' AND cr.refund_id=a.payment_id
          WHERE a.reversed_at IS NULL
          GROUP BY a.transaction_id, (COALESCE(cr.customer_id, p.customer_id, t_1.customer_id))
        )
 SELECT t.transaction_id,
    e.customer_id,
    t.currency,
    t.invoice_currency,
    t.approved_exchange_rate,
    t.received_date,
    e.share_amount::numeric(18,4) AS original_amount,
        CASE
            WHEN t.status = 'USED'::text THEN e.share_amount
            WHEN t.status = 'CANCELLED'::text THEN 0::numeric
            ELSE COALESCE(s.spent, 0::numeric)
        END AS used_amount,
        CASE
            WHEN t.status = 'AVAILABLE'::text THEN GREATEST(0::numeric, e.share_amount - COALESCE(s.spent, 0::numeric))
            ELSE 0::numeric
        END AS remaining_amount,
    t.status
   FROM entitlements e
     JOIN bb_verified_bank_transactions t ON t.transaction_id = e.transaction_id
     LEFT JOIN spent s ON s.transaction_id = e.transaction_id AND s.customer_id = e.customer_id;
CREATE OR REPLACE FUNCTION private.bb_bank_guard_payment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
 tid text:=upper(trim(coalesce(new.transaction_id,'')));
 reg public.bb_verified_bank_transactions%rowtype;
 inv text;
 rate numeric;
 debit numeric;
 spent numeric;
 remains numeric;
 tolerance numeric;
 outlet_limit numeric;
 outlet_spent numeric;
 source text:=upper(trim(coalesce(new.payment_source,'')));
begin
 if tid='' then
   if lower(trim(coalesce(new.payment_method,'')))='bank' then raise exception 'Bank Transaction ID required'; end if;
   return new;
 end if;
 perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||tid));
 -- Nonbank references must stay unique too, even without the old index.
 if lower(trim(coalesce(new.payment_method,'')))<>'bank' then
   if exists(select 1 from public.payments p where upper(trim(coalesce(p.transaction_id,'')))=tid)
   then raise exception 'Transaction ID already exists'; end if;
   return new;
 end if;
 if exists(select 1 from public.company_deposits where upper(trim(coalesce(collection_transaction_id,'')))=tid)
 then raise exception 'Bank Transaction ID already used by company deposit'; end if;
 select * into reg from public.bb_verified_bank_transactions where upper(trim(transaction_id))=tid for update;
 if not found then
  -- Only a registered, AVAILABLE wallet may reuse its real transfer ID.
  -- For unregistered/manual IDs keep the original strict uniqueness rule.
  if exists(select 1 from public.payments p where upper(trim(coalesce(p.transaction_id,'')))=tid)
  then raise exception 'Transaction ID already exists'; end if;
  if not public.bb_is_admin() then
   raise exception 'Manual Bank Transaction ID is Admin-only. Staff must choose an Admin-registered bank payment.';
  end if;
  return new;
 end if;
 if source not in ('INVOICE','RECEIVABLE') then
  raise exception 'Verified customer bank balance must be used from Invoice or A/R collection';
 end if;
 if reg.status<>'AVAILABLE' then raise exception 'Verified bank balance already fully used or cancelled'; end if;

 if nullif(new.customer_id,'') is null then
   raise exception 'Bank payment customer is required';
 end if;
 if exists(select 1 from public.bb_bank_outlet_shares s where s.transaction_id=reg.transaction_id) then
   if not exists(select 1 from public.bb_bank_outlet_shares s
       where s.transaction_id=reg.transaction_id and s.customer_id=new.customer_id) then
     raise exception 'Customer has no approved share of this bank receipt';
   end if;
 elsif new.customer_id<>reg.customer_id then
   raise exception 'Verified bank balance belongs to another customer';
 end if;
 inv:=upper(trim(coalesce(new.currency,'')));
 if inv not in ('USD','KHR') then raise exception 'Unsupported invoice currency'; end if;
 rate:=case when reg.currency=inv then 1
   when coalesce(reg.approved_exchange_rate,0)>1 then reg.approved_exchange_rate
   else new.exchange_rate end;
 if reg.currency<>inv then
  if rate is null or rate<=1 or abs(coalesce(new.exchange_rate,0)-rate)>0.000001 then
   raise exception 'Payment exchange rate must match the approved or invoice exchange rate';
  end if;
 end if;
 if reg.bank_name is not null and lower(trim(coalesce(new.bank_payment,'')))<>lower(trim(reg.bank_name)) then
  raise exception 'Verified bank receiving bank does not match';
 end if;
 if coalesce(new.amount,0)<=0 then raise exception 'Bank balance usage amount must be positive'; end if;
 debit:=case when reg.currency=inv then new.amount
   when reg.currency='KHR' then new.amount*rate
   else new.amount/rate end;
 select coalesce(sum(a.applied_bank_amount),0) into spent
 from public.bb_bank_balance_allocations a where a.transaction_id=reg.transaction_id and a.reversed_at is null;
 remains:=reg.amount-spent;
 tolerance:=case when reg.currency='KHR' then 0.5 else 0.005 end;
 outlet_limit:=null;
 outlet_spent:=0;
 select s.allocated_amount INTO outlet_limit
 from public.bb_bank_outlet_shares s
 where s.transaction_id=reg.transaction_id AND s.customer_id=new.customer_id;
 if outlet_limit is not null then
   select coalesce(sum(a.applied_bank_amount),0) INTO outlet_spent
   from public.bb_bank_balance_allocations a
   left join public.payments p on p.payment_id=a.payment_id
   left join private.bb_customer_balance_refunds cr on a.payment_source='REFUND' and cr.refund_id=a.payment_id
   where a.transaction_id=reg.transaction_id and coalesce(cr.customer_id,p.customer_id)=new.customer_id
     and a.reversed_at is null;
   if outlet_spent>=outlet_limit or debit>outlet_limit-outlet_spent+tolerance then
     raise exception 'Outlet bank balance insufficient: remaining % %',
       greatest(outlet_limit-outlet_spent,0),reg.currency;
   end if;
 end if;
 if remains<=0 or debit>remains+tolerance then
   raise exception 'Bank balance insufficient: remaining % %',greatest(remains,0),reg.currency;
 end if;
 debit:=least(debit,remains);
 if outlet_limit is not null THEN debit:=least(debit,outlet_limit-outlet_spent); END IF;
 insert into public.bb_bank_balance_allocations(transaction_id,payment_id,payment_source,
   applied_bank_amount,applied_invoice_amount,invoice_currency)
 values(reg.transaction_id,new.payment_id,case when source='INVOICE' then 'INVOICE' else 'AR' end,
   debit,new.amount,inv);
 new.actual_bank_amount:=debit;
 new.actual_bank_currency:=reg.currency;
 new.approved_bank_rate:=rate;
 if remains-debit<=tolerance then
  update public.bb_verified_bank_transactions set status='USED',
   used_payment_id=new.payment_id,used_at=now() where transaction_id=reg.transaction_id;
 end if;
 return new;
end $function$
;
CREATE OR REPLACE FUNCTION private.bb_wallet_close_small_remainder_v1(p_tid text, p_reason text)
 RETURNS numeric
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
declare
 t public.bb_verified_bank_transactions%rowtype;
 a public.bb_bank_balance_allocations%rowtype;
 v_remaining numeric; v_round numeric; v_owner text; v_limit numeric; v_owner_spent numeric;
begin
 perform pg_advisory_xact_lock(hashtext('BB_BANK_TX_'||upper(btrim(p_tid))));
 select * into t from public.bb_verified_bank_transactions where transaction_id=p_tid for update;
 if not found or t.status not in ('AVAILABLE','USED') then return 0; end if;
 select t.amount-coalesce(sum(x.applied_bank_amount),0) into v_remaining
 from public.bb_bank_balance_allocations x where x.transaction_id=t.transaction_id and x.reversed_at is null;
 v_round:=private.bb_wallet_rounding_amount_v1(t.currency,v_remaining);
 if v_round=0 then return 0; end if;
 -- Attach rounding to one real active allocation. Never consume an untouched receipt.
 -- For shared receipts, the entire remaining amount must belong to that allocation's outlet.
 for a in select x.* from public.bb_bank_balance_allocations x
 join public.payments p on p.payment_id=x.payment_id
 where x.transaction_id=t.transaction_id and x.reversed_at is null
 order by x.created_at desc,x.allocation_id desc
 loop
  select p.customer_id into v_owner from public.payments p where p.payment_id=a.payment_id;
  if exists(select 1 from public.bb_bank_outlet_shares s where s.transaction_id=t.transaction_id) then
   select s.allocated_amount into v_limit from public.bb_bank_outlet_shares s
    where s.transaction_id=t.transaction_id and s.customer_id=v_owner;
   if not found then continue; end if;
   select coalesce(sum(x.applied_bank_amount),0) into v_owner_spent
    from public.bb_bank_balance_allocations x left join public.payments p on p.payment_id=x.payment_id
    left join private.bb_customer_balance_refunds cr on x.payment_source='REFUND' and cr.refund_id=x.payment_id
    where x.transaction_id=t.transaction_id and x.reversed_at is null and coalesce(cr.customer_id,p.customer_id)=v_owner;
   if v_limit-v_owner_spent<v_round then continue; end if;
  elsif v_owner is distinct from t.customer_id then continue;
  end if;
  update public.bb_bank_balance_allocations
   set applied_bank_amount=applied_bank_amount+v_round,rounding_bank_amount=rounding_bank_amount+v_round
   where allocation_id=a.allocation_id and reversed_at is null;
  if not found then raise exception 'Wallet rounding allocation changed';end if;
  update public.bb_verified_bank_transactions
   set status='USED',used_payment_id=coalesce(used_payment_id,a.payment_id),used_at=coalesce(used_at,now())
   where transaction_id=t.transaction_id;
  insert into public.bb_audit_log(actor_user_id,actor_name,module,action,record_type,record_id,reference_no,reason,before_state,after_state,metadata)
   values(auth.uid(),coalesce(nullif(public.bb_actor_name(),''),'BIG BROTHER wallet policy'),'cash_bank','wallet_small_balance_rounding','bb_bank_balance_allocations',a.allocation_id::text,t.transaction_id,p_reason,
    jsonb_build_object('walletRemaining',v_remaining,'allocation',to_jsonb(a),'receiptStatus',t.status),
    jsonb_build_object('walletRemaining',0,'allocation',(select to_jsonb(x) from public.bb_bank_balance_allocations x where x.allocation_id=a.allocation_id),'receiptStatus','USED'),
    jsonb_build_object('currency',t.currency,'roundingAmount',v_round,'paymentId',a.payment_id,'customerId',v_owner,'threshold',case when t.currency='KHR' then 500 else 0.10 end));
  return v_round;
 end loop;
 return 0;
end $function$
;
CREATE OR REPLACE FUNCTION private.bb_wallet_round_after_allocation_v1()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
begin
 if tg_op<>'INSERT' or tg_relid<>'public.bb_bank_balance_allocations'::regclass then raise exception 'Invalid wallet rounding trigger context';end if;
 if new.payment_source='REFUND' then return null;end if;
 if exists(select 1 from public.bb_bank_balance_allocations a where a.allocation_id=new.allocation_id and a.reversed_at is null) then
  perform private.bb_wallet_close_small_remainder_v1(new.transaction_id,'Automatic small balance closure after registered bank use');
 end if;
 return null;
end $function$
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
end;$$;
revoke all on function public.bb_customer_balance_refund_save_v1(jsonb) from public,anon;
grant execute on function public.bb_customer_balance_refund_save_v1(jsonb) to authenticated;

create or replace function public.bb_customer_balance_refund_available_v1(p_salesman text,p_location text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not public.bb_has_module_access('daily_cash_collection','create') or not public.bb_has_location_access(p_location) then raise exception 'Collection access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount) order by d.refund_date,d.refund_id)
 from private.bb_customer_balance_refunds d where d.status='AVAILABLE' and d.salesman_staff_id=p_salesman and d.location_code=p_location),'[]'::jsonb);
end;$$;
revoke all on function public.bb_customer_balance_refund_available_v1(text,text) from public,anon;
grant execute on function public.bb_customer_balance_refund_available_v1(text,text) to authenticated;

create or replace function public.bb_customer_balance_refund_close_details_v1(p_close_id text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if auth.uid() is null or not public.bb_is_active_user() or not (public.bb_has_module_access('daily_cash_collection','view') or public.bb_has_module_access('admin_work','approve')) or not exists(select 1 from public.daily_cash_closes c where c.close_id=p_close_id and (c.requested_by_user_id=auth.uid() or public.bb_is_admin())) then raise exception 'Receipt access denied';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount,'sources',d.sources) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refund_close_snapshots d where d.close_id=p_close_id),'[]'::jsonb);
end;$$;
revoke all on function public.bb_customer_balance_refund_close_details_v1(text) from public,anon;
grant execute on function public.bb_customer_balance_refund_close_details_v1(text) to authenticated;
