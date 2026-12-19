CREATE OR REPLACE FUNCTION public.bb_admin_pending_daily_cash()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_rows jsonb;
begin
  if not public.bb_has_module_access('admin_work','view') then
    raise exception 'Admin Work access denied';
  end if;

  select coalesce(jsonb_agg(q.row_json order by q.close_date desc,q.close_id desc),'[]'::jsonb)
  into v_rows
  from (
    select c.close_date,c.close_id,
      jsonb_build_object(
        'requestId',c.close_id,
        'closeId',c.close_id,
        'requestDate',coalesce(c.close_date::text,c.created_at::text),
        'createdAt',c.created_at::text,
        'salesman',coalesce(c.requested_by_name_snapshot,''),
        'groupCount',1,
        'invoiceCount',coalesce(c.invoice_count,0),
        'cashUSD',coalesce(c.actual_cash_usd,0),
        'cashKHR',coalesce(c.actual_cash_khr,0),
        'expectedUSD',coalesce(c.expected_usd,0),
        'grossExpectedUSD',coalesce(nullif(c.gross_expected_usd,0),c.expected_usd,0),
        'invoiceRefundUSD',coalesce(c.salesman_refund_deduction_usd,0),
        'expenseDeductionUSD',c.salesman_expense_deduction_usd,
        'customerRefundUSD',c.customer_balance_refund_usd,
        'expenseLines',coalesce((select jsonb_agg(jsonb_build_object('expenseId',d.expense_id,'description',d.description,'date',d.expense_date,'currency',d.currency,'amount',d.amount) order by d.expense_date,d.expense_id) from private.bb_salesman_expense_close_snapshots d where d.close_id=c.close_id),'[]'::jsonb),
        'customerRefundLines',coalesce((select jsonb_agg(jsonb_build_object('refundId',d.refund_id,'customer',d.customer_name,'date',d.refund_date,'currency',d.currency,'amount',d.amount,'sources',d.sources) order by d.refund_date,d.refund_id) from private.bb_customer_balance_refund_close_snapshots d where d.close_id=c.close_id),'[]'::jsonb),
        'actualCashUSD',coalesce(c.actual_cash_usd,0),
        'actualCashKHR',coalesce(c.actual_cash_khr,0),
        'closingRate',coalesce(c.closing_exchange_rate,0),
        'actualEquivalentUSD',coalesce(c.actual_equivalent_usd,0),
        'differenceUSD',coalesce(c.difference_usd,0),
        'closeMethod',coalesce(c.close_method,''),
        'bankAccount',coalesce(c.company_bank_account,''),
        'transactionId',coalesce(c.bank_transaction_id,''),
        'depositRate',coalesce(c.deposit_exchange_rate,0),
        'bankDepositUSD',coalesce(c.bank_deposit_usd,0),
        'expectedBankUSD',coalesce(c.expected_bank_usd,0),
        'bankDifferenceUSD',coalesce(c.bank_difference_usd,0),
        'status',coalesce(c.status,''),
        'note',coalesce(c.note,''),
        'invoices',coalesce((
          select jsonb_agg(jsonb_build_object(
            'invoiceId',ci.invoice_id,
            'invoiceNo',ci.invoice_no_snapshot,
            'invoiceDate',coalesce(ci.invoice_date::text,i.invoice_date::text),
            'customer',coalesce(ci.customer_name_snapshot,i.customer_name_snapshot,''),
            'salesperson',coalesce(ci.salesperson_name_snapshot,i.salesperson_name_snapshot,''),
            'locationCode',coalesce(ci.location_code,i.location_code,''),
            'originalInvoiceCurrency',coalesce(i.currency,ci.invoice_currency,'USD'),
            'originalInvoiceAmount',coalesce(i.grand_total,ci.invoice_cash_amount,0),
            'originalInvoiceUSD',case when upper(coalesce(i.currency,ci.invoice_currency,'USD'))='KHR' and coalesce(i.exchange_rate,ci.invoice_exchange_rate,0)>0
              then coalesce(i.grand_total,ci.invoice_cash_amount,0)/coalesce(i.exchange_rate,ci.invoice_exchange_rate)
              else coalesce(i.grand_total,ci.invoice_cash_amount,0) end,
            'originalInvoiceExchangeRate',coalesce(i.exchange_rate,ci.invoice_exchange_rate,0),
            'exchangeRate',coalesce(ci.invoice_exchange_rate,i.exchange_rate,0),
            'currency',coalesce(ci.invoice_currency,i.currency,'USD'),
            'amount',coalesce(ci.invoice_cash_amount,i.amount_paid,0),
            'expectedUSD',coalesce(ci.expected_usd,case when upper(coalesce(i.currency,'USD'))='KHR' and i.exchange_rate>0 then i.amount_paid/i.exchange_rate else i.amount_paid end)
          ) order by ci.invoice_no_snapshot)
          from public.daily_cash_close_invoices ci
          join public.invoices i on i.invoice_id=ci.invoice_id
          where ci.close_id=c.close_id
        ),'[]'::jsonb)
      ) row_json
    from public.daily_cash_closes c
    where lower(coalesce(c.status,'')) in ('pending','processing')
  ) q;

  return jsonb_build_object('success',true,'requests',v_rows,'access',public.bb_admin_work_access_profile());
end;
$function$
;
