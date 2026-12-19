CREATE OR REPLACE FUNCTION public.bb_ar_bank_assistant_list_v1()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_balances jsonb;
  v_invoices jsonb;
  v_all boolean;
BEGIN
  IF auth.uid() IS NULL OR NOT public.bb_has_module_access('accounts_receivable','view') THEN
    RAISE EXCEPTION 'Accounts Receivable view access required';
  END IF;
  v_all := public.bb_has_module_access('route.ar-all','view');
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'transactionId',b.transaction_id,
    'customerId',b.customer_id,'customer',c.customer_name,'locationCode',c.location_code,
    'payer',coalesce(t.payer_name,''),'receivedDate',b.received_date,
    'bankName',coalesce(t.bank_name,''),'currency',b.currency,
    'invoiceCurrency',coalesce(b.invoice_currency,b.currency),
    'exchangeRate',coalesce(b.approved_exchange_rate,1),
    'originalAmount',b.original_amount,'usedAmount',b.used_amount,
    'remainingAmount',b.remaining_amount,
    'consolidationId',coalesce((select g.group_id from private.bb_customer_balance_group_sources g where g.customer_id=b.customer_id and g.transaction_id=b.transaction_id),''),
    'equivalentRemaining',case
       when b.currency=coalesce(b.invoice_currency,b.currency) then b.remaining_amount
       when b.currency='KHR' then b.remaining_amount/nullif(b.approved_exchange_rate,0)
       else b.remaining_amount*b.approved_exchange_rate end
  ) ORDER BY b.received_date,b.transaction_id,b.customer_id),'[]'::jsonb)
  INTO v_balances
  FROM public.bb_bank_balance_snapshot b
  JOIN public.bb_verified_bank_transactions t ON t.transaction_id=b.transaction_id
  JOIN public.customers c ON c.customer_id=b.customer_id AND c.active=true
  WHERE b.status='AVAILABLE' AND b.remaining_amount>0 AND t.status='AVAILABLE'
    AND (public.bb_is_admin() OR
       (v_all AND private.bb_ar_has_assigned_location(c.location_code)) OR
       (NOT v_all AND private.bb_ar_has_assigned_location(c.location_code)));

  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'invoiceId',i.invoice_id,'invoiceNo',i.invoice_no,'invoiceDate',i.invoice_date,
    'customerId',i.customer_id,'customer',i.customer_name_snapshot,
    'locationCode',c.location_code,'saleLocationCode',i.location_code,'currency',i.currency,'outstanding',i.outstanding,
    'pendingRequestId',coalesce(pr.request_id,'')
  ) ORDER BY i.invoice_date,i.invoice_no,i.invoice_id),'[]'::jsonb)
  INTO v_invoices
  FROM public.invoices i
  JOIN public.customers c ON c.customer_id=i.customer_id
  LEFT JOIN LATERAL (
    SELECT r.request_id FROM public.ar_request_allocations a
    JOIN public.ar_payment_requests r ON r.request_id=a.request_id
    WHERE a.invoice_id=i.invoice_id AND lower(coalesce(r.status,''))='processing'
    ORDER BY r.created_at DESC LIMIT 1
  ) pr ON true
  WHERE i.outstanding>0
    AND lower(btrim(coalesce(i.payment_method,''))) IN
       ('credit','partially paid in cash','partially paid in bank')
    AND (public.bb_is_admin()
       OR (v_all AND private.bb_ar_has_assigned_location(c.location_code))
       OR (NOT v_all AND private.bb_ar_has_assigned_location(c.location_code)))
    AND EXISTS (SELECT 1 FROM public.bb_bank_balance_snapshot b
       JOIN public.bb_verified_bank_transactions t ON t.transaction_id=b.transaction_id
       WHERE b.customer_id=i.customer_id AND b.status='AVAILABLE'
         AND b.remaining_amount>0 AND t.status='AVAILABLE');

  RETURN jsonb_build_object('success',true,'balances',v_balances,'invoices',v_invoices,
    'canSubmit',public.bb_has_module_access('accounts_receivable','create'),
    'canApprove',public.bb_is_admin() AND public.bb_has_module_access('accounts_receivable','approve'),
    'canConsolidate',public.bb_has_module_access('accounts_receivable','edit'),
    'canRefund',public.bb_is_admin() AND public.bb_has_module_access('accounts_receivable','edit'),
    'scope',case when public.bb_is_admin() then 'ADMIN'
       else 'ASSIGNED_LOCATIONS' end);
END;
$function$
;
