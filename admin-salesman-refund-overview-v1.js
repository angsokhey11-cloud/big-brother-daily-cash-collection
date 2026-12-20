/* BIG BROTHER — read-only, unified salesman cash deductions overview. */
(function(){
'use strict';
const labels={invoice:'Invoice reversal refund',customer:'Customer balance refund',expense:'Salesman expense'};
const statuses={AVAILABLE:'Available',CLAIMED:'Pending close',USED:'Approved close',REVERSED:'Reversed'};
const text=v=>String(v??'');
const esc=v=>text(v).replace(/[&<>"']/g,m=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[m]));
const dateLabel=v=>typeof window.dailyCashSummaryDate==='function'?window.dailyCashSummaryDate(v):String(v||'—').replace(/^(\d{4})-(\d{2})-(\d{2})(?:.*)$/,(m,y,mo,d)=>d+'-'+(['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][Number(mo)-1]||mo)+'-'+y);
const fmtUSD=v=>'$'+Number(v||0).toLocaleString('en-US',{minimumFractionDigits:2,maximumFractionDigits:2});
const fmtKHR=v=>'៛'+Number(v||0).toLocaleString('en-US',{maximumFractionDigits:0});
const money=(v,c)=>c==='KHR'?fmtKHR(v):fmtUSD(v);
function normalize(result){
 if(!result?.success||!Array.isArray(result.rows)||!Array.isArray(result.customerRefunds)||!Array.isArray(result.expenses))throw Error('Unified deductions response unavailable. Refresh after database update.');
 return [...result.rows.map(x=>({...x,source:'invoice',id:x.refundId,amount:x.amount??x.amountUSD,currency:x.currency||'USD',reference:x.invoiceNo})),...result.customerRefunds.map(x=>({...x,source:'customer',id:x.refundId,reference:x.customer||x.customerId})),...result.expenses.map(x=>({...x,source:'expense',id:x.expenseId,reference:x.description}))].sort((a,b)=>text(b.date).localeCompare(text(a.date))||text(b.createdAt).localeCompare(text(a.createdAt))||text(b.id).localeCompare(text(a.id)));
}
function totals(rows){return rows.reduce((t,x)=>{if(x.currency==='USD')t.USD+=Math.round(Number(x.amount)*100);if(x.currency==='KHR')t.KHR+=Math.round(Number(x.amount));return t;},{USD:0,KHR:0});}
const fmtTotals=t=>fmtUSD(t.USD/100)+' · '+fmtKHR(t.KHR);
const unsettled=x=>x.status==='AVAILABLE'||x.status==='CLAIMED';
function boot(){
 const root=document.querySelector('.wrap')||document.body;
 if(document.getElementById('bbAdminRefundOverview'))return;
 const section=document.createElement('details');section.id='bbAdminRefundOverview';
 section.className='panel';section.style.cssText='margin:0 0 12px';
 section.innerHTML='<summary style="padding:11px 14px;font-size:14px;font-weight:800;cursor:pointer;color:#173b60">Salesman Cash Deductions — Admin Overview <span id="bbDeductionHeadline" style="float:right;font-size:12px;color:#775014">Loading…</span></summary><div style="border-top:1px solid #dfe6ef;padding:12px 14px"><div style="display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap"><p style="font-size:12px;color:#617089;margin:0;flex:1">Both refund sources and salesman expenses. Available can be selected in a new cash close; pending close is reserved. Dates do not hide unsettled items. Read-only overview.</p><button type="button" class="btn secondary" id="bbAdminRefundRefresh">Refresh Deductions</button></div><div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:8px"><select id="bbDeductionLocation" aria-label="Deduction location"><option value="">All deduction locations</option></select><select id="bbDeductionSource" aria-label="Deduction source"><option value="">All sources</option><option value="invoice">Invoice reversal refunds</option><option value="customer">Customer balance refunds</option><option value="expense">Salesman expenses</option></select><select id="bbDeductionStatus" aria-label="Deduction status"><option value="pending">Unsettled (available + pending close)</option><option value="AVAILABLE">Available only</option><option value="CLAIMED">Pending close only</option><option value="all">All history</option><option value="USED">Approved close</option><option value="REVERSED">Reversed</option></select></div><div id="bbAdminRefundRows" style="overflow-x:auto;margin-top:8px">Loading deductions…</div></div>';
 const mobile=window.BBDailyCashMobileAdapter;
 if(mobile)section.hidden=true;
 root.insertAdjacentElement('afterbegin',section);
 const $=id=>section.querySelector('#'+id),container=$('bbAdminRefundRows'),headline=$('bbDeductionHeadline'),refreshBtn=$('bbAdminRefundRefresh'),loc=$('bbDeductionLocation'),source=$('bbDeductionSource'),status=$('bbDeductionStatus');
 let rows=[],loaded=false,loading=false,mainLocation='';
 function locationName(code){try{return (typeof locationMap!=='undefined'&&locationMap[text(code).toLowerCase()])||text(code);}catch(_){return text(code);}}
 function locations(){
  const prev=loc.value,values=[...new Set(rows.map(x=>text(x.locationCode)).filter(Boolean))].sort();
  if(prev&&!values.includes(prev))values.push(prev);
  loc.replaceChildren(new Option('All deduction locations',''),...values.map(code=>new Option(locationName(code)+(locationName(code)!==code?' · '+code:''),code)));
  loc.value=prev;
 }
 function syncMainLocation(){
  const main=document.getElementById('locationFilter'),v=text(main?.value);
  if(v===mainLocation)return;
  mainLocation=v;
  if(!v){loc.value='';return;}
  const match=Array.from(loc.options).find(o=>o.value&&(o.value===v||locationName(o.value)===v));
  if(match)loc.value=match.value;
  else{const keys=typeof locationMap!=='undefined'?Object.keys(locationMap||{}):[],code=keys.find(k=>locationMap[k]===v)||v;const known=rows.find(x=>text(x.locationCode).toLowerCase()===text(code).toLowerCase());const value=known?.locationCode||code;loc.add(new Option(v,value));loc.value=value;}
 }
 function render(){
  if(!loaded)return;
  const scope=rows.filter(x=>!loc.value||text(x.locationCode).toLowerCase()===loc.value.toLowerCase()||locationName(x.locationCode)===loc.value);
  const open=scope.filter(unsettled),available=scope.filter(x=>x.status==='AVAILABLE'),claimed=scope.filter(x=>x.status==='CLAIMED'),approved=scope.filter(x=>x.status==='USED');
  headline.textContent=open.length+' unsettled · '+fmtTotals(totals(open));
  const cards=document.createElement('div');cards.style.cssText='display:flex;gap:8px;flex-wrap:wrap;margin:10px 0;font-size:12px';
  for(const [label,set] of [['Invoice reversal refunds',open.filter(x=>x.source==='invoice')],['Customer balance refunds',open.filter(x=>x.source==='customer')],['Salesman expenses',open.filter(x=>x.source==='expense')],['Available to deduct',available],['Pending close',claimed],['Approved close',approved]]){
   const item=document.createElement('div');item.style.cssText='flex:1;min-width:135px;background:#f5f9fd;border:1px solid #dce6ef;border-radius:7px;padding:7px 9px';item.innerHTML='<div style="color:#617089">'+esc(label)+' ('+set.length+')</div><b>'+esc(fmtTotals(totals(set)))+'</b>';cards.append(item);
  }
  container.replaceChildren(cards);
  const visible=scope.filter(x=>(!source.value||x.source===source.value)&&(status.value==='all'||(status.value==='pending'?unsettled(x):x.status===status.value)));
  if(!visible.length){container.append('No deductions match this view.');return;}
  const table=document.createElement('table');table.style.cssText='width:100%;border-collapse:collapse;font-size:12px;white-space:nowrap';
  table.innerHTML='<thead><tr>'+['Date','Source','Reference / ID','Salesman','Location','Deduction','Status','Close','Gross Closed (USD)','Source deductions closed (USD)','Net Closed (USD)'].map(x=>'<th style="text-align:left;padding:9px;border-bottom:1px solid #ddd">'+x+'</th>').join('')+'</tr></thead><tbody>'+visible.map(x=>'<tr>'+[dateLabel(x.date),labels[x.source],text(x.reference||'—')+' · '+text(x.id),x.salesmanStaffId,locationName(x.locationCode),money(x.amount,x.currency),statuses[x.status]||x.status,x.closeId||'—',x.closeId?fmtUSD(x.grossCollectionUSD):'—',x.closeId?fmtUSD(x.refundCollectionUSD):'—',x.closeId?fmtUSD(x.netExpectedUSD):'—'].map(v=>'<td style="padding:9px;border-bottom:1px solid #e3e8ef">'+esc(v)+'</td>').join('')+'</tr>').join('')+'</tbody>';
  container.append(table);
 }
 async function refresh(){
  if(loading)return;
  loading=true;refreshBtn.disabled=true;headline.textContent='Refreshing…';
  try{
   rows=normalize(await (mobile?mobile.rpc('bb_admin_salesman_refund_overview_v1'):window.BBDailyCashAdapter.adminRefundOverview()));loaded=true;section.hidden=false;locations();syncMainLocation();render();
   }catch(e){if(mobile){section.hidden=true;container.replaceChildren();}loaded=false;rows=[];headline.textContent='Unavailable';container.textContent='Deduction overview unavailable: '+(e?.message||e);}
  finally{loading=false;refreshBtn.disabled=false;}
 }
 for(const control of [loc,source,status])control.addEventListener('change',render);
 refreshBtn.addEventListener('click',refresh);
 section.addEventListener('toggle',()=>{if(section.open)void refresh();});
 const main=document.getElementById('locationFilter');main?.addEventListener('change',()=>{syncMainLocation();render();});
 const original=window.applyFilters;
 if(typeof original==='function')window.applyFilters=function(...args){const r=original.apply(this,args);syncMainLocation();render();return r;};
 const oldLoad=window.loadInvoices;
 if(typeof oldLoad==='function')window.loadInvoices=async function(...args){try{return await oldLoad.apply(this,args);}finally{if(args[0]===true)void refresh();}};
 void refresh();
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',boot,{once:true});else boot();
})();
