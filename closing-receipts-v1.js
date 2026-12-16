/* Read-only receipt history and print/share, from committed submission records. */
(function(){
'use strict';
if(window.BBClosingReceiptV1)return;
const adapter=window.BBDailyCashAdapter;
if(!adapter)return;
const $=id=>document.getElementById(id);
const money=(n,c)=>(c==='KHR'?'៛':'$')+Number(n||0).toLocaleString('en-US',{minimumFractionDigits:c==='KHR'?0:2,maximumFractionDigits:c==='KHR'?2:2});
const account=()=>{try{return String(JSON.parse(localStorage.getItem('BB_SUPABASE_DEV_SESSION_V1')||'null')?.user?.id||'')}catch(_){return ''}};
const esc=v=>String(v??'').replace(/[&<>"']/g,ch=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
const dt=v=>{const d=new Date(v);return Number.isFinite(d.getTime())?new Intl.DateTimeFormat('en-GB',{timeZone:'Asia/Phnom_Penh',day:'2-digit',month:'short',year:'numeric',hour:'2-digit',minute:'2-digit'}).format(d):String(v||'—')};
const day=v=>{const m=String(v||'').match(/^(\d{4})-(\d{2})-(\d{2})/);return m?m[3]+'-'+['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][Number(m[2])-1]+'-'+m[1]:String(v||'—')};
let owner='',epoch=0,offset=0,rows=[],hasMore=false,selected=null,busy=false,mode='list',searchTimer=0,receiptId='';
const status=r=>[r.salesStatus?'Sales: '+r.salesStatus:'',r.arStatus?'A/R: '+r.arStatus:''].filter(Boolean).join(' · ')||'Unknown';
const valid=()=>!!owner&&owner===account()&&$('bbReceiptDialog')?.open;
function notice(s){$('bbReceiptNotice').textContent=s||''}
function openDialog(){
 const d=$('bbReceiptDialog');if(!d)return false;
 const next=account();if(!next){alert('Please sign in to BIG BROTHER.');return false;}
 owner=next;
 if(!d.open)d.showModal();
 return true;
}
function close(){document.body.classList.remove('bb-receipt-print');epoch++;owner='';selected=null;rows=[];busy=false;clearTimeout(searchTimer);$('bbReceiptBody').replaceChildren();$('bbReceiptDialog').close()}
function renderList(){
 const body=$('bbReceiptBody');body.innerHTML='<div class="bb-receipt-table bb-receipt-history"><table><colgroup><col style="width:23%"><col style="width:22%"><col style="width:13%"><col style="width:14%"><col style="width:16%"><col style="width:12%"></colgroup><thead><tr><th>Receipt / Date</th><th>Salesman / Location</th><th>USD</th><th>KHR</th><th>Approval status</th><th>Action</th></tr></thead><tbody>'+rows.map((r,i)=>'<tr><td><strong>'+esc(r.receiptId)+'</strong><small>'+esc(dt(r.submittedAt))+'</small></td><td>'+esc(r.salesman)+'<small>'+esc(r.location)+'</small></td><td>'+money(r.totalUSD,'USD')+'</td><td>'+money(r.totalKHR,'KHR')+'</td><td>'+esc(status(r))+'</td><td class="bb-receipt-action"><button type="button" class="bb-receipt-view" data-receipt-index="'+i+'" aria-label="View receipt '+esc(r.receiptId)+'">View</button></td></tr>').join('')+'</tbody></table></div>';
 if(!rows.length&&!busy)body.insertAdjacentHTML('beforeend','<p>No closing receipts found.</p>');
 $('bbReceiptMore').hidden=!hasMore;$('bbReceiptMore').disabled=busy;
}
function setMode(v){
 mode=v;const list=v==='list';$('bbReceiptSearch').hidden=!list;$('bbReceiptBack').hidden=list;$('bbReceiptPrint').hidden=list;$('bbReceiptShare').hidden=list;$('bbReceiptMore').hidden=true;
 $('bbReceiptTitle').textContent=list?'Closing Receipts':'Cash Collection Closing Receipt';
 $('bbReceiptPrint').disabled=true;$('bbReceiptShare').disabled=true;
}
async function list(reset=true){
 if(!openDialog())return;
 if(!reset&&(busy||!hasMore))return;
 const token=++epoch;selected=null;receiptId='';setMode('list');
 if(reset){rows=[];offset=0;hasMore=false}
 busy=true;notice('Loading closing receipts…');renderList();
 try{
   const data=await adapter.rpc('bb_dcc_closing_receipts_v1',{p_receipt_id:'',p_query:$('bbReceiptSearch').value.trim().slice(0,160),p_offset:offset});
   if(token!==epoch||!valid())return;
   if(!data?.success||!Array.isArray(data.receipts))throw Error('Receipt list unavailable');
   const seen=new Set(rows.map(r=>r.receiptId));for(const r of data.receipts)if(!seen.has(r.receiptId)){seen.add(r.receiptId);rows.push(r);}
   offset+=data.receipts.length;hasMore=data.hasMore===true;notice('');
 }catch(e){if(token===epoch&&valid())notice(String(e?.message||e))}
 finally{if(token===epoch&&valid()){busy=false;renderList()}}
}
function lineTable(title,lines){
 if(!Array.isArray(lines)||!lines.length)return '';
 const usd=lines.filter(x=>x.currency==='USD').reduce((n,x)=>n+Number(x.amount||0),0),khr=lines.filter(x=>x.currency==='KHR').reduce((n,x)=>n+Number(x.amount||0),0);
 return '<h3>'+title+'</h3><div class="bb-receipt-table"><table><thead><tr><th>Invoice / Customer</th><th>Date</th><th>USD</th><th>KHR</th></tr></thead><tbody>'+lines.map(x=>'<tr><td><strong>'+esc(x.invoiceNo)+'</strong><small>'+esc(x.customer)+'</small>'+(x.requestId?'<small>'+esc(x.requestId)+' · '+esc(x.status)+'</small>':'')+'</td><td>'+esc(day(x.date))+'</td><td>'+(x.currency==='USD'?money(x.amount,'USD'):'—')+'</td><td>'+(x.currency==='KHR'?money(x.amount,'KHR'):'—')+'</td></tr>').join('')+'<tr><th colspan="2">Invoice-currency subtotal</th><th>'+money(usd,'USD')+'</th><th>'+money(khr,'KHR')+'</th></tr></tbody></table></div>';
}
function renderReceipt(r){
 $('bbReceiptBody').innerHTML='<article id="bbReceiptPaper"><header><h1>BIG BROTHER</h1><p>Sales &amp; Accounting System</p><h2>CASH COLLECTION CLOSING RECEIPT</h2></header><dl>'+
 [['Receipt No.',r.receiptId],['Submitted',dt(r.submittedAt)],['Salesman',r.salesman],['Location',r.location],['Submitted by',r.submittedBy],['Method',r.method],['Approval status',status(r)]].map(x=>'<dt>'+esc(x[0])+'</dt><dd>'+esc(x[1])+'</dd>').join('')+'</dl>'+
 lineTable('Cash sales invoices',r.salesLines)+lineTable('Old A/R cash collection',r.arLines)+
 '<div class="bb-receipt-splits"><p>Counted sales cash: <strong>'+money(r.salesCashUSD,'USD')+' · '+money(r.salesCashKHR,'KHR')+'</strong></p><p>Old A/R cash: <strong>'+money(r.arUSD,'USD')+' · '+money(r.arKHR,'KHR')+'</strong></p>'+
 (Number(r.refundUSD)>0?'<p>Salesman refund deduction: '+money(r.refundUSD,'USD')+'</p>':'')+
 (Number(r.closingRate)>0?'<p>Closing rate: '+esc(r.closingRate)+' KHR / USD</p>':'')+
 (r.method==='Deposit to Company Bank'?'<p>Bank deposit: '+money(r.bankDepositUSD,'USD')+' (not a cash handover)</p>':'')+'</div>'+
 '<section class="bb-receipt-total"><strong>'+(r.cashCounted?'TOTAL PHYSICAL CASH SUBMITTED':'TOTAL A/R CASH REQUESTED')+'</strong><div>'+money(r.totalUSD,'USD')+' &nbsp; · &nbsp; '+money(r.totalKHR,'KHR')+'</div></section>'+
 (r.cashCounted?'':'<p class="bb-receipt-note">A/R-only submission records requested amounts in invoice currencies. A separate physical cash count and collecting salesman were not recorded by that workflow.</p>')+
 '<p class="bb-receipt-note">Receipt confirms submission, not Admin approval. Cash sales line amounts are in original transaction currencies; counted currencies may differ. Review approval status before treating this as a cleared transaction.</p>'+
 '<footer><div>Submitted by / signature</div><div>Salesman / signature</div></footer></article>';
 $('bbReceiptPrint').disabled=false;$('bbReceiptShare').disabled=false;
}
async function detail(id,submitted=false){
 if(!id||!openDialog())return;
 const token=++epoch;selected=null;receiptId=id;setMode('detail');$('bbReceiptBody').replaceChildren();
 notice((submitted?'Successfully submitted to Admin · ':'')+id+' · Loading receipt…');
 try{
  const data=await adapter.rpc('bb_dcc_closing_receipts_v1',{p_receipt_id:id,p_query:'',p_offset:0});
  if(token!==epoch||!valid())return;
  const r=data?.receipts?.find(x=>x.receiptId===id);
  if(!data?.success||!r)throw Error('Receipt not found or access denied');
  selected=r;renderReceipt(r);notice(submitted?'Successfully submitted to Admin. Approval is separate.':'');
 }catch(e){if(token===epoch&&valid())notice((submitted?'Submission succeeded. Do not submit again. ':'')+String(e?.message||e)+' — use Refresh or Closing Receipts.')}
}
function shareText(r){
 const parts=['BIG BROTHER — Cash Collection Closing Receipt',r.receiptId+' · '+dt(r.submittedAt),'Salesman: '+r.salesman+' · '+r.location,'Submitted by: '+r.submittedBy,'Method: '+r.method,'Approval: '+status(r)];
 for(const [label,lines] of [['Cash sales',r.salesLines],['Old A/R cash',r.arLines]])if(lines?.length){parts.push(label);for(const x of lines)parts.push(x.invoiceNo+' · '+x.customer+' · '+money(x.amount,x.currency));}
 parts.push('Sales cash counted: '+money(r.salesCashUSD,'USD')+' · '+money(r.salesCashKHR,'KHR'),'A/R cash requested: '+money(r.arUSD,'USD')+' · '+money(r.arKHR,'KHR'),(r.cashCounted?'Total physical cash submitted: ':'Total A/R cash requested (no separate physical count): ')+money(r.totalUSD,'USD')+' · '+money(r.totalKHR,'KHR'),'Submission receipt — Admin approval is separate.');
 if(Number(r.refundUSD)>0)parts.push('Salesman refund deduction: '+money(r.refundUSD,'USD'));
 if(r.method==='Deposit to Company Bank')parts.push('Bank deposit: '+money(r.bankDepositUSD,'USD'));
 return parts.join('\n');
}
async function share(){
 if(!valid()||!selected)return;const text=shareText(selected);
 try{if(navigator.share)await navigator.share({title:'BIG BROTHER '+selected.receiptId,text});else if(navigator.clipboard?.writeText){await navigator.clipboard.writeText(text);notice('Receipt copied. Paste into Telegram or your preferred app.')}else throw Error('Copy is unavailable');}
 catch(e){if(e?.name==='AbortError')return;if(!valid())return;const ta=document.createElement('textarea');ta.value=text;ta.readOnly=true;ta.style.width='100%';ta.rows=8;$('bbReceiptBody').prepend(ta);ta.focus();ta.select();notice('Select and copy the receipt text to share.')}
}
function boot(){
 const anchor=$('dailyCashSummaryBtn');if(!anchor||$('bbReceiptDialog'))return;
 const entry=document.createElement('button');entry.type='button';entry.className='btn secondary';entry.textContent='Closing Receipts';entry.id='bbClosingReceiptsBtn';anchor.before(entry);
 entry.onclick=()=>{$('bbReceiptSearch').value='';void list(true)};
 const d=document.createElement('dialog');d.id='bbReceiptDialog';
 d.innerHTML='<div class="bb-receipt-shell"><div class="bb-receipt-head"><h2 id="bbReceiptTitle">Closing Receipts</h2><button type="button" id="bbReceiptBack" hidden>Back</button><button type="button" id="bbReceiptRefresh">Refresh</button><button type="button" id="bbReceiptPrint" hidden>Print / Save PDF</button><button type="button" id="bbReceiptShare" hidden>Share / Copy</button><button type="button" id="bbReceiptClose">Close</button></div><div id="bbReceiptNotice" role="status"></div><input id="bbReceiptSearch" type="search" placeholder="Search receipt, salesman or location"><div id="bbReceiptBody"></div><button type="button" id="bbReceiptMore" hidden>Load next 50</button></div>';
 document.body.append(d);
 const css=document.createElement('style');css.textContent=
 '#bbReceiptDialog{width:min(920px,calc(100vw - 20px));max-width:none;max-height:94dvh;padding:0;border:1px solid #bfd0e3;border-radius:12px;color:#173b60;background:#fff;box-shadow:0 18px 60px #173b6050}#bbReceiptDialog::backdrop{background:#112d4990}#bbReceiptDialog [hidden]{display:none!important}.bb-receipt-shell{display:flex;flex-direction:column;max-height:93dvh;gap:10px;padding:12px;min-width:0}.bb-receipt-head{display:flex;align-items:center;gap:7px;flex-wrap:wrap}.bb-receipt-head h2{font-size:17px;flex:1;margin:0}#bbReceiptDialog button{border:1px solid #b8cde3;border-radius:7px;background:#f3f8fe;color:#174579;min-height:32px;padding:6px 10px;cursor:pointer;font-weight:700}#bbReceiptDialog button:disabled{opacity:.5}#bbReceiptSearch{padding:10px;border:1px solid #bdcede;border-radius:7px;width:100%}#bbReceiptNotice{font-size:12px;color:#415f7a}#bbReceiptBody{overflow:auto;min-height:0;flex:1}.bb-receipt-table{overflow:auto}#bbReceiptDialog .bb-receipt-table table{width:100%;min-width:0!important;border-collapse:collapse;font-size:12px}#bbReceiptDialog .bb-receipt-history table{table-layout:fixed}#bbReceiptDialog .bb-receipt-table th,#bbReceiptDialog .bb-receipt-table td{white-space:normal;overflow-wrap:anywhere}#bbReceiptDialog .bb-receipt-action{white-space:nowrap;text-align:center}#bbReceiptDialog .bb-receipt-view{background:#225bc0;color:#fff;border-color:#225bc0;max-width:100%;padding:6px 10px}.bb-receipt-table th,.bb-receipt-table td{text-align:left;padding:9px 7px;border-bottom:1px solid #dce5ef;vertical-align:top}.bb-receipt-table th{background:#edf4fa}.bb-receipt-table small{display:block;color:#536e88;font-size:11px;margin-top:3px}#bbReceiptPaper{max-width:760px;margin:auto;padding:14px;color:#152e46}#bbReceiptPaper header{text-align:center;border-bottom:1px solid #b8c8d8;padding-bottom:10px}#bbReceiptPaper h1{font-size:25px;margin:0}#bbReceiptPaper h2{font-size:17px;margin:6px 0}#bbReceiptPaper h3{font-size:15px;margin:14px 0 7px}#bbReceiptPaper dl{display:grid;grid-template-columns:minmax(85px,1fr) minmax(0,2fr);gap:6px;font-size:12px}#bbReceiptPaper dd{margin:0;overflow-wrap:anywhere}#bbReceiptPaper dt{color:#536e88}.bb-receipt-splits{font-size:12px}.bb-receipt-total{border:1px solid #b8cde3;padding:13px;text-align:center;background:#edf5fd;border-radius:8px}.bb-receipt-total div{font-size:22px;font-weight:800;margin-top:6px}.bb-receipt-note{font-size:11px;color:#526d83}#bbReceiptPaper footer{display:grid;grid-template-columns:1fr 1fr;gap:24px;margin-top:48px;text-align:center;font-size:12px}#bbReceiptPaper footer div{border-top:1px solid #879cad;padding-top:5px}@media(max-width:600px){.bb-receipt-head h2{flex-basis:100%}#bbReceiptDialog .bb-receipt-history table{min-width:560px!important}#bbReceiptDialog .bb-receipt-history th:last-child,#bbReceiptDialog .bb-receipt-history td:last-child{position:sticky;right:0;background:#fff;box-shadow:-3px 0 4px #173b6010}#bbReceiptDialog .bb-receipt-history th:last-child{background:#edf4fa}#bbReceiptPaper{padding:6px}}@media print{body.bb-receipt-print> *:not(#bbReceiptDialog){display:none!important}body.bb-receipt-print{margin:0!important;padding:0!important;background:white!important}body.bb-receipt-print #bbReceiptDialog{display:block!important;position:static!important;inset:auto!important;max-height:none!important;width:100%!important;margin:0!important;border:0!important;box-shadow:none!important;overflow:visible!important}body.bb-receipt-print #bbReceiptDialog::backdrop{background:transparent!important}body.bb-receipt-print .bb-receipt-shell,body.bb-receipt-print #bbReceiptBody{max-height:none!important;overflow:visible!important;display:block!important;padding:0!important}body.bb-receipt-print .bb-receipt-head,body.bb-receipt-print #bbReceiptNotice,body.bb-receipt-print #bbReceiptSearch,body.bb-receipt-print #bbReceiptMore{display:none!important}body.bb-receipt-print .bb-receipt-table{overflow:visible!important}body.bb-receipt-print .bb-receipt-table table{min-width:0!important}body.bb-receipt-print tr{break-inside:avoid}body.bb-receipt-print #bbReceiptPaper{max-width:none!important}}';
 document.head.append(css);
 $('bbReceiptClose').onclick=close;$('bbReceiptBack').onclick=()=>list(true);$('bbReceiptRefresh').onclick=()=>mode==='detail'?detail(receiptId):list(true);$('bbReceiptMore').onclick=()=>list(false);
 $('bbReceiptSearch').oninput=()=>{clearTimeout(searchTimer);epoch++;searchTimer=setTimeout(()=>list(true),220)};
 $('bbReceiptBody').onclick=e=>{const b=e.target.closest('button[data-receipt-index]');if(b&&valid()){const r=rows[Number(b.dataset.receiptIndex)];if(r)void detail(r.receiptId)}};
 $('bbReceiptPrint').onclick=()=>{if(!valid()||!selected)return;document.body.classList.add('bb-receipt-print');const clean=()=>document.body.classList.remove('bb-receipt-print');window.addEventListener('afterprint',clean,{once:true});try{window.print()}catch(e){clean();notice(String(e?.message||e))}};
 $('bbReceiptShare').onclick=share;
 d.addEventListener('cancel',e=>{e.preventDefault();close()});window.addEventListener('storage',()=>{if(d.open&&!valid())close()});
 window.BBClosingReceiptV1={showSubmitted:id=>{void detail(String(id||''),true)}};
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',boot,{once:true});else boot();
})();
