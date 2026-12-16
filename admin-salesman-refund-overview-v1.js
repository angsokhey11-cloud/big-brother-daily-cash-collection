(function(){
'use strict';
async function boot(){
 const root=document.querySelector('.wrap')||document.body;
 if(document.getElementById('bbAdminRefundOverview'))return;
 const section=document.createElement('details');section.id='bbAdminRefundOverview';
 section.className='panel';section.style.cssText='margin:0 0 12px';
 section.innerHTML='<summary style="padding:11px 14px;font-size:14px;font-weight:800;cursor:pointer;color:#173b60">Salesman Customer Refunds — Admin Overview</summary><div style="border-top:1px solid #dfe6ef;padding:12px 14px"><div style="display:flex;justify-content:space-between;align-items:center;gap:10px;flex-wrap:wrap"><p style="font-size:12px;color:#617089;margin:0;flex:1">All salesman-paid refunds. AVAILABLE can be used in a new collection; CLAIMED belongs to a pending close; USED belongs to an approved close.</p><button type="button" class="btn secondary" id="bbAdminRefundRefresh">Refresh Refunds</button></div><div id="bbAdminRefundRows" style="overflow-x:auto;margin-top:8px">Open to load refund details.</div></div>';
 root.insertAdjacentElement('afterbegin',section);
 const container=section.querySelector('#bbAdminRefundRows');
 const esc=v=>String(v??'').replace(/[&<>"']/g,m=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[m]));
 const fmt=v=>'$'+Number(v||0).toFixed(2);
 let loaded=false,loading=false;
 const refreshBtn=section.querySelector('#bbAdminRefundRefresh');
 async function refresh(){
  if(loading||!section.open)return;
  loading=true;refreshBtn.disabled=true;
  container.textContent='Loading refunds...';
  try{
   const result=await window.BBDailyCashAdapter.adminRefundOverview();
   const rows=result?.rows||[];loaded=true;
   const available=rows.filter(x=>x.status==='AVAILABLE').reduce((a,x)=>a+Number(x.amountUSD||0),0);
   const claimed=rows.filter(x=>x.status==='CLAIMED').reduce((a,x)=>a+Number(x.amountUSD||0),0);
   const used=rows.filter(x=>x.status==='USED').reduce((a,x)=>a+Number(x.amountUSD||0),0);
   const sums=document.createElement('div');sums.style.cssText='display:flex;gap:16px;flex-wrap:wrap;margin:12px 0;font-size:13px;font-weight:700';
   sums.textContent='Available: '+fmt(available)+'  |  Pending Close: '+fmt(claimed)+'  |  Approved: '+fmt(used);
   container.replaceChildren(sums);
   if(!rows.length){container.append('No salesman refund records yet.');return;}
   const table=document.createElement('table');table.style.cssText='width:100%;border-collapse:collapse;font-size:12px;white-space:nowrap';
   table.innerHTML='<thead><tr>'+['Refund ID','Invoice','Salesman','Location','Deduction','Status','Close','Gross Closed','Refunds Closed','Net Closed'].map(x=>'<th style="text-align:left;padding:9px;border-bottom:1px solid #ddd">'+x+'</th>').join('')+'</tr></thead><tbody>'+rows.map(x=>'<tr>'+[x.refundId,x.invoiceNo,x.salesmanStaffId,x.locationCode,fmt(x.amountUSD),x.status,x.closeId||'—',x.closeId?fmt(x.grossCollectionUSD):'—',x.closeId?fmt(x.refundCollectionUSD):'—',x.closeId?fmt(x.netExpectedUSD):'—'].map(v=>'<td style="padding:9px;border-bottom:1px solid #e3e8ef">'+esc(v)+'</td>').join('')+'</tr>').join('')+'</tbody>';
   container.appendChild(table);
  }catch(e){loaded=false;container.textContent='Refund overview unavailable: '+(e?.message||e);}
  finally{loading=false;refreshBtn.disabled=false;}
 }
 refreshBtn.addEventListener('click',refresh);
 section.addEventListener('toggle',()=>{if(section.open&&!loaded)void refresh();});
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',boot,{once:true});else boot();
})();