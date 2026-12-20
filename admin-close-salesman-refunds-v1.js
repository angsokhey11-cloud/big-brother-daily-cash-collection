/* BIG BROTHER — selected salesman cash deduction panel, development candidate. */
(function(){
'use strict';
const oldOpen=window.openCashRequest,oldExpected=window.expectedCloseUSD,oldPost=window.apiPost,oldRecalculate=window.recalculateClose;
if(typeof oldOpen!=='function'||typeof oldExpected!=='function'||typeof oldPost!=='function'){
 console.error('Cash deduction integration markers unavailable');return;
}
let refunds=[],expenses=[],customerRefunds=[],generation=0,ready=false;
const $=id=>document.getElementById(id);
const selected=id=>Array.from(document.querySelectorAll('#'+id+' input:checked')).map(x=>x.value);
const picked=(items,id,key)=>{const ids=new Set(selected(id));return items.filter(x=>ids.has(x[key]));};
const refundTotal=()=>picked(refunds,'bbRefundChoices','refundId').reduce((n,x)=>n+Number(x.amountUSD||0),0);
function expenseTotals(){
 return picked(expenses,'bbExpenseChoices','expenseId').reduce((r,x)=>{r[x.currency]+=Number(x.amount);return r;},{USD:0,KHR:0});
}
function customerRefundTotals(){return picked(customerRefunds,'bbCustomerRefundChoices','refundId').reduce((r,x)=>{r[x.currency]+=Number(x.amount);return r;},{USD:0,KHR:0});}
function equiv(x){const rate=Number($('closingRate')?.value);return x.KHR>0&&!(rate>0)?NaN:x.USD+(x.KHR?x.KHR/rate:0);}
function expenseEquivalent(){return equiv(expenseTotals());}
function customerRefundEquivalent(){return equiv(customerRefundTotals());}
const gross=()=>Number(oldExpected());
const dateLabel=v=>typeof window.dailyCashSummaryDate==='function'?window.dailyCashSummaryDate(v):String(v||'—').replace(/^(\d{4})-(\d{2})-(\d{2})(?:.*)$/,(m,y,mo,d)=>d+'-'+(['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][Number(mo)-1]||mo)+'-'+y);
function checkDeductions(){
 const e=expenseTotals(),r=customerRefundTotals(),rate=Number($('closingRate')?.value);
 const sale={USD:0,KHR:0};
 for(const inv of (typeof selectedCloseInvoices==='function'?selectedCloseInvoices():[])){
  const c=String(inv.currency||'USD').toUpperCase();
  if(c in sale)sale[c]+=Math.round(Number(inv.amountPaid||0)*(c==='USD'?100:1));
 }
 const missingRate=e.KHR+r.KHR>0&&!(rate>0);
 const overCurrency=['USD','KHR'].filter(c=>Math.round((e[c]+r[c])*(c==='USD'?100:1))>sale[c]);
 const currencyMessage=overCurrency.length?'Selected deductions exceed selected '+overCurrency.join(' / ')+' sale cash. Current settlement requires the same currency.':'';
 return {missingRate,currencyMessage,reason:!ready?'Loading deduction lists':missingRate?'Enter closing exchange rate':currencyMessage};
}
window.BBCashGrossExpectedUSD=gross;
window.BBCashDeductionState=checkDeductions;
const usd=n=>Number.isFinite(n)?'$'+n.toFixed(2):'Enter closing rate';
const native=(n,c)=>c==='KHR'?Number(n).toLocaleString('en-US')+' KHR':usd(Number(n));
function display(){
 if($('bbRefundGross'))$('bbRefundGross').textContent=usd(gross());
 if($('bbRefundDeduct'))$('bbRefundDeduct').textContent=usd(refundTotal());
 const e=expenseTotals();
 if($('bbExpenseDeduct'))$('bbExpenseDeduct').textContent=native(e.USD,'USD')+' · '+native(e.KHR,'KHR');
 const r=customerRefundTotals();
 if($('bbCustomerRefundDeduct'))$('bbCustomerRefundDeduct').textContent=native(r.USD,'USD')+' · '+native(r.KHR,'KHR');
 if($('bbRefundNet'))$('bbRefundNet').textContent=usd(gross()-refundTotal()-expenseEquivalent()-customerRefundEquivalent());
 const issue=checkDeductions(),msg=$('bbCashDeductionNotice');if(msg){msg.textContent=[issue.missingRate?'Enter the closing exchange rate to calculate net cash.':'',issue.currencyMessage].filter(Boolean).join(' ');msg.hidden=!msg.textContent;}
}
const box=document.createElement('div');
box.id='bbSalesmanRefundBox';box.className='field';box.style.cssText='padding:12px;margin:10px 0;border:1px solid #cadced;border-radius:9px;background:#f5faff';
box.innerHTML='<label>Invoice Refund Deductions</label><div id="bbRefundChoices" style="font-size:12px"></div><label style="display:block;margin-top:10px">Customer Balance Refunds</label><div id="bbCustomerRefundChoices" style="font-size:12px"></div><label style="display:block;margin-top:10px">Expenses paid from collected cash</label><div id="bbExpenseChoices" style="font-size:12px"></div><div style="margin-top:8px;font-size:12px">Gross: <b id="bbRefundGross">$0.00</b> · Refunds: <b id="bbRefundDeduct">$0.00</b> · Balance refunds: <b id="bbCustomerRefundDeduct">$0.00</b> · Expenses: <b id="bbExpenseDeduct">$0.00</b> · Net handover: <b id="bbRefundNet">$0.00</b></div><div id="bbCashDeductionNotice" hidden style="font-size:12px;color:#9b421c;margin-top:8px" role="status"></div>';
const host=document.querySelector('.close-metrics');
if(!host)return;
host.insertAdjacentElement('beforebegin',box);
const changed=()=>{display();if(typeof recalculateClose==='function')recalculateClose();};
$('closingRate')?.addEventListener('input',display);
window.expectedCloseUSD=function(){return ready?gross()-refundTotal()-expenseEquivalent()-customerRefundEquivalent():NaN;};
window.BBCashDeductionsReady=()=>ready;
if(typeof oldRecalculate==='function')window.recalculateClose=function(...args){
 const calc=oldRecalculate.apply(this,args),issue=checkDeductions();
 if($('closePageTotal'))$('closePageTotal').textContent='Selected Total: '+usd(gross());
 const expected=$('closeExpectedUSD'),difference=$('closeDifference'),actual=$('closeActualEquivalent'),match=$('closeMatchStatus');
 const actualMissing=Number($('actualCashKHR')?.value)>0&&!(Number($('closingRate')?.value)>0);
 const pending=issue.missingRate||!ready||!Number.isFinite(calc.expected);
 if(pending&&expected)expected.textContent=!ready?'Loading deductions…':'Enter closing rate';
 if((pending||actualMissing)&&difference)difference.textContent='—';
 if(actualMissing&&actual)actual.textContent='Enter closing rate';
 const blockReason=issue.reason||(actualMissing?'Enter closing exchange rate':'');
 if(blockReason){if(match){match.textContent=!ready?'LOADING DEDUCTIONS':issue.missingRate||actualMissing?'ENTER EXCHANGE RATE':'CHECK CASH CURRENCY';match.style.color='#c93c46';}const card=$('closeResultCard');if(card){card.classList.remove('good');card.classList.add('bad');}}
 display();
 return {...calc,matched:!blockReason&&calc.matched,blockReason,missingRate:issue.missingRate||actualMissing,grossExpected:gross()};
};
window.apiPost=async function(params){
 if(params?.action==='dccCreateRequest'){
   let data;try{data=JSON.parse(params.requestData||'{}')}catch(e){throw Error('Invalid collection payload')}
   if(!ready)throw Error('Deduction lists are not ready. Reopen the cash close to retry.');
   const issue=checkDeductions();if(issue.reason)throw Error(issue.reason);
   data.refundIds=selected('bbRefundChoices');data.expenseIds=selected('bbExpenseChoices');data.customerRefundIds=selected('bbCustomerRefundChoices');
   params={...params,requestData:JSON.stringify(data)};
 }
 return oldPost(params);
};
function renderChoices(id,rows,key,label,empty){
 const el=$(id);if(!el)return;el.replaceChildren();
 if(!rows.length){el.textContent=empty;return;}
 for(const x of rows){
  const l=document.createElement('label');l.style.cssText='display:flex;gap:8px;align-items:center;margin:7px 0';
  const c=document.createElement('input');c.type='checkbox';c.value=x[key];c.style.width='auto';
  c.addEventListener('change',changed);l.append(c,document.createTextNode(label(x)));el.appendChild(l);
 }
}
window.openCashRequest=function(...args){
 const token=++generation;refunds=[];expenses=[];customerRefunds=[];ready=false;
 $('bbRefundChoices').textContent='Loading available invoice refunds…';$('bbExpenseChoices').textContent='Loading available expenses…';$('bbCustomerRefundChoices').textContent='Loading available customer balance refunds…';
 const result=oldOpen.apply(this,args);
 const first=(typeof selectedCloseInvoices==='function'?selectedCloseInvoices():[])[0];
 if(!first||$('cashRequestOverlay')?.classList.contains('hidden'))return result;
 const loc=String(first.locationCode||''),staff=String(first.salespersonStaffId||'');
 if(!loc||!staff){for(const id of ['bbRefundChoices','bbExpenseChoices','bbCustomerRefundChoices'])$(id).textContent='Missing salesman or location.';changed();return result;}
 const current=()=>token===generation&&!$('cashRequestOverlay')?.classList.contains('hidden');
 const lookup={p_salesman:staff,p_location:loc};
 const mobile=window.BBDailyCashMobileAdapter,adapter=mobile||window.BBDailyCashAdapter;
 const request=mobile?adapter.rpc('bb_salesman_mobile_deductions_available_v1',lookup).then(x=>[x.invoiceRefunds,x.expenses,x.customerRefunds]):Promise.all([adapter.rpc('bb_salesman_invoice_refunds_for_close_v1',lookup),adapter.rpc('bb_salesman_expense_available_v1',lookup),adapter.rpc('bb_customer_balance_refund_available_v1',lookup)]);
 request.then(([r,e,c])=>{
  if(!current())return;
  refunds=Array.isArray(r)?r:[];expenses=Array.isArray(e)?e:[];customerRefunds=Array.isArray(c)?c:[];
  renderChoices('bbRefundChoices',refunds,'refundId',x=>x.refundId+' · '+x.invoiceNo+' · -'+usd(Number(x.amountUSD)),'No eligible invoice refunds.');
  renderChoices('bbExpenseChoices',expenses,'expenseId',x=>dateLabel(x.date)+' · '+x.description+' · '+x.expenseId+' · -'+native(x.amount,x.currency),'No available expenses.');
  renderChoices('bbCustomerRefundChoices',customerRefunds,'refundId',x=>dateLabel(x.date)+' · '+x.customer+' · '+x.refundId+' · -'+native(x.amount,x.currency),'No available customer balance refunds.');
  ready=true;changed();
 }).catch(e=>{if(current()){ready=false;for(const id of ['bbRefundChoices','bbExpenseChoices','bbCustomerRefundChoices'])$(id).textContent='Deduction list unavailable: '+(e?.message||e)+' · Reopen to retry.';changed();}});
 changed();return result;
};
document.querySelector('#closeExpectedUSD')?.closest('.close-metric')?.querySelector('small')?.replaceChildren(document.createTextNode('Net Expected Cash'));
})();