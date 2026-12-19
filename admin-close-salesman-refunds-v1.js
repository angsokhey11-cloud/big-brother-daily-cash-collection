/* BIG BROTHER — selected salesman cash deduction panel, development candidate. */
(function(){
'use strict';
const oldOpen=window.openCashRequest,oldExpected=window.expectedCloseUSD,oldPost=window.apiPost;
if(typeof oldOpen!=='function'||typeof oldExpected!=='function'||typeof oldPost!=='function'){
 console.error('Cash deduction integration markers unavailable');return;
}
let refunds=[],expenses=[],generation=0;
const $=id=>document.getElementById(id);
const selected=id=>Array.from(document.querySelectorAll('#'+id+' input:checked')).map(x=>x.value);
const picked=(items,id,key)=>{const ids=new Set(selected(id));return items.filter(x=>ids.has(x[key]));};
const refundTotal=()=>picked(refunds,'bbRefundChoices','refundId').reduce((n,x)=>n+Number(x.amountUSD||0),0);
function expenseTotals(){
 return picked(expenses,'bbExpenseChoices','expenseId').reduce((r,x)=>{r[x.currency]+=Number(x.amount);return r;},{USD:0,KHR:0});
}
function expenseEquivalent(){const x=expenseTotals(),rate=Number($('closingRate')?.value);return x.KHR>0&&!(rate>0)?NaN:x.USD+(x.KHR?x.KHR/rate:0);}
const gross=()=>Number(oldExpected());
const usd=n=>Number.isFinite(n)?'$'+n.toFixed(2):'Enter closing rate';
const native=(n,c)=>c==='KHR'?Number(n).toLocaleString('en-US')+' KHR':usd(Number(n));
function display(){
 if($('bbRefundGross'))$('bbRefundGross').textContent=usd(gross());
 if($('bbRefundDeduct'))$('bbRefundDeduct').textContent=usd(refundTotal());
 const e=expenseTotals();
 if($('bbExpenseDeduct'))$('bbExpenseDeduct').textContent=native(e.USD,'USD')+' · '+native(e.KHR,'KHR');
 if($('bbRefundNet'))$('bbRefundNet').textContent=usd(gross()-refundTotal()-expenseEquivalent());
}
const box=document.createElement('div');
box.id='bbSalesmanRefundBox';box.className='field';box.style.cssText='padding:12px;margin:10px 0;border:1px solid #cadced;border-radius:9px;background:#f5faff';
box.innerHTML='<label>Salesman Refund Deductions</label><div id="bbRefundChoices" style="font-size:12px"></div><label style="display:block;margin-top:10px">Expenses paid from collected cash</label><div id="bbExpenseChoices" style="font-size:12px"></div><div style="margin-top:8px;font-size:12px">Gross: <b id="bbRefundGross">$0.00</b> · Refunds: <b id="bbRefundDeduct">$0.00</b> · Expenses: <b id="bbExpenseDeduct">$0.00</b> · Net handover: <b id="bbRefundNet">$0.00</b></div>';
const host=document.querySelector('.close-metrics');
if(!host)return;
host.insertAdjacentElement('beforebegin',box);
const changed=()=>{display();if(typeof recalculateClose==='function')recalculateClose();};
$('closingRate')?.addEventListener('input',display);
window.expectedCloseUSD=function(){return gross()-refundTotal()-expenseEquivalent();};
window.apiPost=async function(params){
 if(params?.action==='dccCreateRequest'){
   let data;try{data=JSON.parse(params.requestData||'{}')}catch(e){throw Error('Invalid collection payload')}
   data.refundIds=selected('bbRefundChoices');data.expenseIds=selected('bbExpenseChoices');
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
 const token=++generation;refunds=[];expenses=[];
 $('bbRefundChoices').textContent='Loading available refunds…';$('bbExpenseChoices').textContent='Loading available expenses…';
 const result=oldOpen.apply(this,args);
 const first=(typeof selectedCloseInvoices==='function'?selectedCloseInvoices():[])[0];
 if(!first||$('cashRequestOverlay')?.classList.contains('hidden'))return result;
 const loc=String(first.locationCode||''),staff=String(first.salespersonStaffId||'');
 if(!loc||!staff){$('bbRefundChoices').textContent='Missing salesman or location.';$('bbExpenseChoices').textContent='Missing salesman or location.';changed();return result;}
 const current=()=>token===generation&&!$('cashRequestOverlay')?.classList.contains('hidden');
 Promise.resolve(window.BBDailyCashAdapter.refundAvailable()).then(data=>{
  if(!current())return;refunds=(data.rows||[]).filter(x=>x.status==='AVAILABLE'&&x.locationCode===loc&&x.salesmanStaffId===staff);
  renderChoices('bbRefundChoices',refunds,'refundId',x=>x.refundId+' · '+x.invoiceNo+' · -'+usd(Number(x.amountUSD)),'No eligible invoice refunds.');changed();
 }).catch(e=>{if(current())$('bbRefundChoices').textContent='Could not load refunds: '+(e?.message||e)});
 window.BBDailyCashAdapter.rpc('bb_salesman_expense_available_v1',{p_salesman:staff,p_location:loc}).then(data=>{
  if(!current())return;expenses=Array.isArray(data)?data:[];
  renderChoices('bbExpenseChoices',expenses,'expenseId',x=>x.date+' · '+x.description+' · '+x.expenseId+' · -'+native(x.amount,x.currency),'No available expenses.');changed();
 }).catch(e=>{if(current())$('bbExpenseChoices').textContent='Could not load expenses: '+(e?.message||e)});
 changed();return result;
};
document.querySelector('#closeExpectedUSD')?.closest('.close-metric')?.querySelector('small')?.replaceChildren(document.createTextNode('Net Expected Cash'));
})();