/* Read-only receipt history and print/share, from committed submission records. */
(function(){
'use strict';
if(window.BBClosingReceiptV1)return;
const adapter=window.BBDailyCashMobileAdapter||window.BBDailyCashAdapter;
if(!adapter)return;
const $=id=>document.getElementById(id);
const money=(n,c)=>(c==='KHR'?'៛':'$')+Number(n||0).toLocaleString('en-US',{minimumFractionDigits:c==='KHR'?0:2,maximumFractionDigits:c==='KHR'?2:2});
const account=()=>{try{return String(JSON.parse(localStorage.getItem('BB_SUPABASE_DEV_SESSION_V1')||'null')?.user?.id||'')}catch(_){return ''}};
const esc=v=>String(v??'').replace(/[&<>"']/g,ch=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
const dt=v=>{const d=new Date(v);return Number.isFinite(d.getTime())?new Intl.DateTimeFormat('en-GB',{timeZone:'Asia/Phnom_Penh',day:'2-digit',month:'short',year:'numeric',hour:'2-digit',minute:'2-digit'}).format(d).replace(/^(\d{2}) ([A-Za-z]{3,4}) (\d{4})/,(_,day,month,year)=>day+'-'+month.slice(0,3)+'-'+year):String(v||'—')};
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
 $('bbTgPane').hidden=true;mode=v;const list=v==='list';$('bbReceiptSearch').hidden=!list;$('bbReceiptBack').hidden=list;$('bbReceiptPrint').hidden=list;$('bbReceiptShare').hidden=list;$('bbReceiptMore').hidden=true;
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
 const usd=lines.filter(x=>String(x.currency).toUpperCase()==='USD').reduce((n,x)=>n+Number(x.amount||0),0),khr=lines.filter(x=>String(x.currency).toUpperCase()==='KHR').reduce((n,x)=>n+Number(x.amount||0),0);
 const ar=lines.some(x=>x.requestId);
 return '<h3>'+title+' <span>('+lines.length+')</span></h3><div class="bb-receipt-table bb-receipt-lines"><table><colgroup><col style="width:4%"><col style="width:15%"><col style="width:'+(ar?'27':'41')+'%"><col style="width:16%">'+(ar?'<col style="width:14%">':'')+'<col style="width:12%"><col style="width:12%"></colgroup><thead><tr><th>#</th><th>Invoice No.</th><th>Customer Name</th><th>'+(ar?'Collection Date':'Sale Date')+'</th>'+(ar?'<th>A/R Request / Status</th>':'')+'<th class="bb-receipt-money">USD</th><th class="bb-receipt-money">KHR</th></tr></thead><tbody>'+lines.map((x,i)=>'<tr><td>'+(i+1)+'</td><td><strong>'+esc(x.invoiceNo)+'</strong></td><td>'+esc(x.customer)+'</td><td>'+esc(day(x.date))+'</td>'+(ar?'<td>'+esc(x.requestId||'—')+' · '+esc(x.status||'—')+'</td>':'')+'<td class="bb-receipt-money">'+(String(x.currency).toUpperCase()==='USD'?money(x.amount,'USD'):'—')+'</td><td class="bb-receipt-money">'+(String(x.currency).toUpperCase()==='KHR'?money(x.amount,'KHR'):'—')+'</td></tr>').join('')+'<tr class="bb-receipt-subtotal"><th colspan="'+(ar?5:4)+'">Invoice-currency subtotal</th><th class="bb-receipt-money">'+money(usd,'USD')+'</th><th class="bb-receipt-money">'+money(khr,'KHR')+'</th></tr></tbody></table></div>';
}
function recordedExpenseValue(x){return x.amountUSD!=null?' · '+money(x.amountUSD,'USD')+(x.currency==='KHR'&&Number(x.exchangeRate)>0?' @ '+Number(x.exchangeRate).toLocaleString('en-US',{maximumFractionDigits:6}):''):'';}
function deductionTable(rows){
 if(!Array.isArray(rows)||!rows.length)return '';
 return '<h3>Expenses paid from collected cash <span>('+rows.length+')</span></h3><div class="bb-receipt-table bb-receipt-lines"><table><thead><tr><th>Expense ID</th><th>Description</th><th>Date</th><th class="bb-receipt-money">Deduction</th></tr></thead><tbody>'+rows.map(x=>'<tr><td>'+esc(x.expenseId)+'</td><td>'+esc(x.description)+'</td><td>'+esc(day(x.date))+'</td><td class="bb-receipt-money">−'+money(x.amount,x.currency)+esc(recordedExpenseValue(x))+'</td></tr>').join('')+'</tbody></table></div>';
}
function customerRefundTable(rows){
 if(!Array.isArray(rows)||!rows.length)return '';
 return '<h3>Customer balance refunds <span>('+rows.length+')</span></h3><div class="bb-receipt-table bb-receipt-lines"><table><thead><tr><th>Refund ID</th><th>Customer / Source Receipts</th><th>Date</th><th class="bb-receipt-money">Deduction</th></tr></thead><tbody>'+rows.map(x=>'<tr><td>'+esc(x.refundId)+'</td><td>'+esc(x.customer)+'<small>'+esc((x.sources||[]).map(y=>y.transactionId+' · '+money(y.amount,x.currency)).join(' / '))+'</small></td><td>'+esc(day(x.date))+'</td><td class="bb-receipt-money">−'+money(x.amount,x.currency)+'</td></tr>').join('')+'</tbody></table></div>';
}
function renderReceipt(r){
 const meta=[['Receipt No.',r.receiptId],['Submitted',dt(r.submittedAt)],['Salesman',r.salesman],['Location',r.location],['Submitted by',r.submittedBy],['Method',r.method],['Approval status',status(r)]];
 $('bbReceiptBody').innerHTML='<article id="bbReceiptPaper"><header><div><h1>BIG BROTHER</h1><p>Sales &amp; Accounting System</p></div><h2>CASH COLLECTION CLOSING RECEIPT</h2></header>'+
 '<div class="bb-receipt-overview"><dl>'+meta.map(x=>'<div><dt>'+esc(x[0])+'</dt><dd>'+esc(x[1])+'</dd></div>').join('')+'</dl>'+
 '<section class="bb-receipt-total"><strong>'+(r.cashCounted?'TOTAL PHYSICAL CASH SUBMITTED':'TOTAL A/R CASH REQUESTED')+'</strong><div class="bb-receipt-amounts"><div><small>USD</small><b>'+money(r.totalUSD,'USD')+'</b></div><div><small>KHR</small><b>'+money(r.totalKHR,'KHR')+'</b></div></div>'+
 '<div class="bb-receipt-splits"><span>Sales cash allocation: <b>'+money(r.salesCashUSD,'USD')+' · '+money(r.salesCashKHR,'KHR')+'</b></span><span>Old A/R invoice value: <b>'+money(r.arUSD,'USD')+' · '+money(r.arKHR,'KHR')+'</b></span>'+
 (r.arPhysicalUSD!=null?'<span>A/R cash allocation: '+money(r.arPhysicalUSD,'USD')+' · '+money(r.arPhysicalKHR,'KHR')+'</span>':'')+
 (Number(r.refundUSD)>0?'<span>Salesman refund deduction: '+money(r.refundUSD,'USD')+'</span>':'')+
 (Number(r.closingRate)>0?'<span>Closing rate: '+esc(r.closingRate)+' KHR / USD</span>':'')+
 (r.method==='Deposit to Company Bank'?'<span>Bank deposit: '+money(r.bankDepositUSD,'USD')+' (not a cash handover)</span>':'')+'</div></section></div>'+
 lineTable('Cash sales invoices',r.salesLines)+lineTable('Old A/R cash collection',r.arLines)+customerRefundTable(r.customerRefundLines)+deductionTable(r.expenseLines)+
 (r.cashCounted?'':'<p class="bb-receipt-note">A/R-only submission records requested amounts in invoice currencies. A separate physical cash count and collecting salesman were not recorded by that workflow.</p>')+
 '<p class="bb-receipt-note">Receipt confirms submission, not Admin approval. Invoice line amounts use original transaction currencies; counted currencies may differ.</p>'+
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
  [r.expenseLines,r.customerRefundLines]=r.cashCounted?await Promise.all([adapter.rpc('bb_salesman_expense_close_details_v1',{p_close_id:id}),adapter.rpc('bb_customer_balance_refund_close_details_v1',{p_close_id:id})]):[[],[]];
  if(token!==epoch||!valid())return;
  selected=r;renderReceipt(r);notice(submitted?'Successfully submitted to Admin. Approval is separate.':'');
 }catch(e){if(token===epoch&&valid())notice((submitted?'Submission succeeded. Do not submit again. ':'')+String(e?.message||e)+' — use Refresh or Closing Receipts.')}
}
let deliveryBusy=false;
async function telegramCall(record,fields){
 const host=location.hostname;
 if(host==='localhost'||host==='127.0.0.1'||host.endsWith('.local')||['8081','8083','8443'].includes(location.port)||new URLSearchParams(location.search).get('localbrain')==='1')throw Error('Use the online app to share this receipt.');
 const session=await adapter.ensureSession();
 if(!valid()||record!==selected||session?.user?.id!==owner)throw Error('Sign in again and reopen the receipt.');
 const form=new FormData();
 form.set('receiptId',record.receiptId);
 for(const [k,v] of Object.entries(fields))form.set(k,v);
 const controller=new AbortController(),timeout=setTimeout(()=>controller.abort(),30000);
 try{
   const response=await fetch('https://sjfhlaclgmkwwofzstok.supabase.co/functions/v1/bb-closing-receipt-telegram',{
     method:'POST',headers:{apikey:'sb_publishable_w762jR65CWwlO30fKQsYOw_6L9grx8S',Authorization:'Bearer '+session.access_token},body:form,signal:controller.signal
   });
   const result=await response.json();
   if(!response.ok||!result?.success)throw Error(result?.message||'Telegram delivery was not confirmed.');
   return result;
 }finally{clearTimeout(timeout)}
}
async function chooseTelegram(){
 if(deliveryBusy||!valid()||!selected)return;
 const record=selected,paper=$('bbReceiptPaper'),btn=$('bbReceiptShare');
 const current=()=>valid()&&record===selected&&paper===$('bbReceiptPaper');
 const pane=$('bbTgPane');
 if(!pane.hidden){pane.hidden=true;notice('');return}
 deliveryBusy=true;btn.disabled=true;notice('Checking Telegram destinations…');
 try{
   const {options}=await telegramCall(record,{action:'options'});
   if(!current())return;
   pane.replaceChildren();
   const title=document.createElement('strong');title.textContent='Share '+record.receiptId+' to Telegram';pane.append(title);
   const send=document.createElement('button'),cancel=document.createElement('button');
   send.type=cancel.type='button';send.disabled=true;send.textContent='Send picture';cancel.textContent='Cancel';
   let choice;
   for(const [kind,fallback] of [['personal','My Telegram · No verified Sangha link'],['location','Daily Sale group · No eligible location topic']]){
     const option=options.find(o=>o.kind===kind),label=document.createElement('label'),radio=document.createElement('input');
     radio.type='radio';radio.name='bbTgChoice';radio.disabled=!option;
     radio.onchange=()=>{choice=option;send.disabled=!choice};
     label.append(radio,document.createTextNode(option?.label||fallback));pane.append(label);
   }
   const note=document.createElement('small');note.textContent='The full receipt includes customers, cash and expenses. Check the destination before sending.';
   cancel.onclick=()=>{pane.hidden=true;notice('')};
   send.onclick=async()=>{
     if(!current()||!choice||deliveryBusy)return;
     deliveryBusy=true;send.disabled=btn.disabled=true;pane.hidden=true;
     let sent=0;
     try{
       notice('Preparing receipt pictures…');await document.fonts.ready;
       if(!current())return;
       const files=await renderPages(paper,record.receiptId.replace(/[^a-zA-Z0-9_-]/g,'_'));
       if(!files.length||files.length>100)throw Error('Use Save to Device for this receipt.');
       for(const file of files){
         if(!current())return;
         notice('Sending '+(sent+1)+' of '+files.length+' to '+choice.label+'…');
         const reply=await telegramCall(record,{action:'send',destination:choice.key,page:sent+1,pages:files.length,image:file});
         if(reply.sent!==true||reply.page!==sent+1)throw Error('Telegram did not confirm this page.');
         sent++;
       }
       if(current())notice('Sent '+sent+' picture'+(sent===1?'':'s')+' to '+choice.label+'.');
     }catch(e){if(current())notice(sent+' page(s) confirmed. '+e.message+' Check Telegram before retrying.')}
     finally{deliveryBusy=false;btn.disabled=!selected}
   };
   pane.append(note,send,cancel);pane.hidden=false;notice('');
 }catch(e){if(current())notice('Telegram unavailable. '+e.message)}
 finally{deliveryBusy=false;btn.disabled=!selected}
}
async function renderPages(paper,id){
 // Measure rows first. The PNG follows the content, independently of A4 printing.
 const width=1920,limit=7900,margin=42,inner=width-2*margin;
 const commands=[];
 const canvas=document.createElement('canvas');canvas.width=canvas.height=1;
 const c=canvas.getContext('2d'),files=[];
 const font=(size,bold)=>{c.font=(bold?'700 ':'400 ')+size+'px BBInter,BBKhmer,Arial,"Noto Sans Khmer",sans-serif'};
 const ink='#153454',blue='#1255a0';
 function text(s,x,y,size=19,bold=false,color=ink,align='left'){
   commands.push(()=>{font(size,bold);c.fillStyle=color;c.textAlign=align;c.fillText(s,x,y)});
 }
 function box(x,y,w,h,color){commands.push(()=>{c.fillStyle=color;c.fillRect(x,y,w,h)})}
 function rect(y,h,color){box(margin,y,inner,h,color)}
 function lines(s,w){
   let result=[],line='';
   const parts=String(s).split(/(\s+)/);
   for(const part of parts){
     if(c.measureText(line+part).width>w&&line){result.push(line.trim());line='';}
     if(c.measureText(part).width<=w)line+=part;
     else for(const ch of (typeof Intl.Segmenter==="function"?Array.from(new Intl.Segmenter("km").segment(part),x=>x.segment):Array.from(part))){
       if(c.measureText(line+ch).width>w){result.push(line);line='';}
       line+=ch;
     }
   }
   return [...result,line.trim()];
 }
 let y;
 function start(){

   text('BIG BROTHER',margin,49,38,true,blue);
   text('CASH COLLECTION CLOSING RECEIPT',width-margin,59,30,true,ink,'right');
   text('Sales & Accounting System',margin,78,20,false,'#53708b');rect(94,3,blue);y=110;
 }
 async function finish(more=false){
   const height=Math.ceil(y+76);
   canvas.width=width;canvas.height=height;
   c.fillStyle='white';c.fillRect(0,0,width,height);
   if(more||files.length){
     rect(height-56,2,'#c9daeb');
     text(id,margin,height-22,19,true);
     text('Page '+(files.length+1),width-margin,height-22,19,false,ink,'right');
   }
   for(const draw of commands)draw();
   commands.length=0;
   const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/png'));
   if(!blob)throw Error('Could not create PNG.');
   files.push(new File([blob],'BIG-BROTHER-'+id+'-'+String(files.length+1).padStart(2,'0')+'.png',{type:'image/png'}));
 }
 async function space(h){
   if(y+h>limit-78){await finish(true);start();return true}
   return false;
 }
 async function paragraph(s,bold=false){
   font(20,bold);
   for(const line of lines(s,inner-32)){
     await space(35);text(line,margin+4,y+25,20,bold);y+=35;
   }
 }
 start();
 const groups=Array.from(paper.querySelectorAll('dl>div'));
 const total=paper.querySelector('.bb-receipt-total');
 const left=1080,half=left/2,tx=margin+left+10,tw=inner-left-10,top=y;
 for(let i=0;i<groups.length;i+=2){
   font(22,true);
   const pair=groups.slice(i,i+2).map(group=>({
     label:group.querySelector('dt').textContent,
     parts:lines(group.querySelector('dd').textContent,(i+1===groups.length?left:half)-194)
   }));
   pair.forEach(({label,parts},j)=>{
     const x=margin+j*half;
     text(label,x,y+27,21,false,'#47627b');
     parts.forEach((line,k)=>text(line,x+174,y+27+k*35,22,true));
   });
   y+=Math.max(...pair.map(g=>g.parts.length))*35;
 }
 font(19,false);
 const details=Array.from(total.querySelectorAll('.bb-receipt-splits span')).flatMap(span=>lines(span.textContent,tw-40));
 const amounts=Array.from(total.querySelectorAll('.bb-receipt-amounts>div'),d=>d.querySelector('small').textContent+'  '+d.querySelector('b').textContent);
 font(29,true);
 const stacked=amounts.some(t=>c.measureText(t).width>tw/2-30);
 const offset=stacked?145:105;
 const th=offset+details.length*30+8;
 box(tx,top,tw,th,'#edf5ff');
 text(total.querySelector('strong').textContent,tx+tw/2,top+32,21,true,ink,'center');
 amounts.forEach((value,i)=>text(value,tx+tw*(stacked?0.5:i?0.75:0.25),top+75+(stacked?i*40:0),29,true,blue,'center'));
 details.forEach((line,i)=>text(line,tx+20,top+offset+15+i*30,19));
 y=Math.max(y,top+th)+4;
 if(y>limit-78)throw Error('Receipt details are too long. Use Print / PDF.');
 for(const table of paper.querySelectorAll('.bb-receipt-lines table')){
   const title=table.parentElement.previousElementSibling.textContent;
   const weights=({4:[17,36,16,31],6:[5,16,33,16,14,16],7:[5,13,22,14,22,12,12]})[table.rows[0].cells.length];
   if(!weights)throw Error('Unsupported table. Use Print / PDF.');
   const layout=Array.from(table.rows,row=>{
     let pos=0;const bold=row.cells[0].tagName==='TH';font(22,bold);
     const cells=Array.from(row.cells,td=>{
       const w=weights.slice(pos,pos+td.colSpan).reduce((a,b)=>a+b,0)*inner/100;pos+=td.colSpan;
       return {w,right:td.classList.contains('bb-receipt-money'),parts:lines(td.innerText||td.textContent,w-24)};
     });
     return {cells,bold,h:Math.max(...cells.map(x=>x.parts.length))*34+6};
   });
   function draw(row,i){
     let x=margin;rect(y,row.h,row.bold?'#deecfb':i%2?'#f4f8fd':'#ffffff');
     for(const cell of row.cells){
       cell.parts.forEach((s,j)=>text(s,x+(cell.right?cell.w-12:12),y+28+j*34,22,row.bold,ink,cell.right?'right':'left'));
       x+=cell.w;
     }
     y+=row.h;
   }
   function heading(){text(title,margin+8,y+34,25,true,blue);y+=50;draw(layout[0],0)}
   await space(50+layout[0].h+layout[1].h);heading();
   for(let i=1;i<layout.length;i++){
     if(await space(layout[i].h))heading();
     if(y+layout[i].h>limit-78)throw Error('A row exceeds the page. Use Print / PDF.');
     draw(layout[i],i);
   }
 }
 y+=12;
 for(const note of paper.querySelectorAll('.bb-receipt-note'))await paragraph(note.textContent);
 await space(110);y+=60;
 paper.querySelectorAll('footer div').forEach((div,i)=>{
   const x=margin+inner*(i?0.75:0.25);
   box(x-235,y,470,2,'#91a9c1');
   text(div.textContent,x,y+32,21,false,ink,'center');
 });
 y+=40;await finish();canvas.width=0;return files;
}

async function picture(shareImage){
 const record=selected,paper=$('bbReceiptPaper');
 if(!record||!valid()||!paper)return;
 const current=()=>valid()&&selected===record&&paper===$('bbReceiptPaper');
 try{
   notice('Preparing PNG…');await document.fonts.ready;
   const files=await renderPages(paper,record.receiptId.replace(/[^a-zA-Z0-9_-]/g,'_'));
   if(!current())return;
   if(shareImage&&navigator.canShare?.({files})){
     try{await navigator.share({files,title:'BIG BROTHER '+record.receiptId});if(current())notice('');return}
     catch(e){if(e.name==='AbortError')throw e}
   }
   if(shareImage&&files.length===1&&navigator.clipboard?.write&&window.ClipboardItem){
     try{await navigator.clipboard.write([new ClipboardItem({'image/png':files[0]})]);if(current())notice('Picture copied. Paste it into your Telegram chat.');return}catch{}
   }
   if(!current())return;
   if(shareImage&&$('mcSaveReceipt')){$('mcSaveReceipt').click();return}
   notice(shareImage?'Attach the saved PNG files in Telegram. ':'PNG ready. ');
   files.forEach((f,i)=>{
     const a=document.createElement('a');a.download=f.name;a.href=URL.createObjectURL(f);a.textContent=' Page '+(i+1)+' ';
     $('bbReceiptNotice').append(a);if(i===0)a.click();
     setTimeout(()=>{URL.revokeObjectURL(a.href);a.remove()},300000);
   });
 }catch(e){if(current())notice(e.name==='AbortError'?'':e.message)}
}
function boot(){
 const anchor=$('dailyCashSummaryBtn');if(!anchor||$('bbReceiptDialog'))return;
 const entry=document.createElement('button');entry.type='button';entry.className='btn secondary';entry.textContent='Closing Receipts';entry.id='bbClosingReceiptsBtn';anchor.before(entry);
 entry.onclick=()=>{$('bbReceiptSearch').value='';void list(true)};
 const d=document.createElement('dialog');d.id='bbReceiptDialog';
 d.innerHTML='<div class="bb-receipt-shell"><div class="bb-receipt-head"><h2 id="bbReceiptTitle">Closing Receipts</h2><button type="button" id="bbReceiptBack" hidden>Back</button><button type="button" id="bbReceiptRefresh">Refresh</button><button type="button" id="bbReceiptPrint" hidden>Print / Save PDF</button><button type="button" id="bbReceiptShare" hidden>Share to Telegram</button><button type="button" id="bbReceiptClose">Close</button></div><div id="bbReceiptNotice" role="status"></div><input id="bbReceiptSearch" type="search" placeholder="Search receipt, salesman or location"><div id="bbReceiptBody"></div><button type="button" id="bbReceiptMore" hidden>Load next 50</button></div>';
 document.body.append(d);
 const css=document.createElement('style');css.textContent=
 '#bbReceiptDialog{box-sizing:border-box;width:90vw;height:90dvh;max-width:none;max-height:90dvh;margin:auto;inset:0;padding:0;border:1px solid #bfd0e3;border-radius:12px;color:#173b60;background:#fff;box-shadow:0 18px 60px #173b6050}#bbReceiptDialog::backdrop{background:#112d4990}#bbReceiptDialog [hidden]{display:none!important}.bb-receipt-shell{display:flex;flex-direction:column;box-sizing:border-box;height:100%;max-height:100%;gap:8px;padding:12px;min-width:0;min-height:0}.bb-receipt-head{display:flex;align-items:center;gap:7px;flex-wrap:wrap}.bb-receipt-head h2{font-size:17px;flex:1;margin:0}#bbReceiptDialog button{border:1px solid #b8cde3;border-radius:7px;background:#f3f8fe;color:#174579;min-height:32px;padding:6px 10px;cursor:pointer;font-weight:700}#bbReceiptDialog button:disabled{opacity:.5}#bbReceiptSearch{padding:10px;border:1px solid #bdcede;border-radius:7px;width:100%}#bbReceiptNotice{font-size:12px;color:#415f7a}#bbReceiptBody{overflow:auto;min-height:0;flex:1}.bb-receipt-table{overflow:auto}#bbReceiptDialog .bb-receipt-table table{width:100%;min-width:0!important;border-collapse:collapse;font-size:12px}#bbReceiptDialog .bb-receipt-history table{table-layout:fixed}#bbReceiptDialog .bb-receipt-table th,#bbReceiptDialog .bb-receipt-table td{white-space:normal;overflow-wrap:anywhere}#bbReceiptDialog .bb-receipt-action{white-space:nowrap;text-align:center}#bbReceiptDialog .bb-receipt-view{background:#225bc0;color:#fff;border-color:#225bc0;max-width:100%;padding:6px 10px}.bb-receipt-table th,.bb-receipt-table td{text-align:left;padding:9px 7px;border-bottom:1px solid #dce5ef;vertical-align:top}.bb-receipt-table th{background:#edf4fa}.bb-receipt-table small{display:block;color:#536e88;font-size:11px;margin-top:3px}#bbReceiptPaper{box-sizing:border-box;width:100%;max-width:none;margin:auto;padding:8px 12px;color:#152e46}#bbReceiptPaper header{display:flex;align-items:center;justify-content:space-between;gap:12px;flex-wrap:wrap;border-bottom:1px solid #b8c8d8;padding-bottom:6px}#bbReceiptPaper h1{font-size:29.4px;margin:0}#bbReceiptPaper header p{font-size:15.4px;margin:2px 0 0}#bbReceiptPaper h2{font-size:23.8px;margin:0}#bbReceiptPaper h3{font-size:19.6px;margin:9px 0 4px}#bbReceiptPaper h3 span{font-size:15.4px;font-weight:400;color:#536e88}.bb-receipt-overview{display:grid;grid-template-columns:minmax(0,1.25fr) minmax(0,1fr);gap:12px;align-items:start;margin:8px 0}#bbReceiptPaper dl{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:5px 12px;font-size:16.8px;margin:0}#bbReceiptPaper dl>div{min-width:0;display:grid;grid-template-columns:minmax(68px,auto) minmax(0,1fr);gap:6px;align-items:start}#bbReceiptPaper dd{margin:0;overflow-wrap:anywhere;font-weight:600}#bbReceiptPaper dt{color:#536e88}.bb-receipt-splits{font-size:15.4px;display:flex;flex-wrap:wrap;justify-content:space-between;gap:3px 12px;text-align:left;padding-top:5px}.bb-receipt-total{border:1px solid #b8cde3;padding:7px 10px;text-align:center;background:#edf5fd;border-radius:8px;font-size:15.4px}.bb-receipt-amounts{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin:4px 0}.bb-receipt-amounts small{display:block;color:#536e88;font-size:14.0px}.bb-receipt-amounts b{font-size:25.2px;font-variant-numeric:tabular-nums;overflow-wrap:anywhere}#bbReceiptDialog .bb-receipt-lines table{table-layout:fixed}#bbReceiptDialog .bb-receipt-lines th,#bbReceiptDialog .bb-receipt-lines td{padding:4px 7px;line-height:1.3;vertical-align:middle;font-size:16.8px}#bbReceiptDialog .bb-receipt-money{text-align:right;font-variant-numeric:tabular-nums}.bb-receipt-subtotal th{background:#edf4fa}.bb-receipt-note{font-size:15.4px;color:#526d83;margin:7px 0}#bbReceiptPaper footer{display:grid;grid-template-columns:1fr 1fr;gap:24px;margin-top:24px;text-align:center;font-size:16.8px}#bbReceiptPaper footer div{border-top:1px solid #879cad;padding-top:4px}@media(max-width:1000px){.bb-receipt-overview{grid-template-columns:1fr}#bbReceiptPaper dl{grid-template-columns:repeat(2,minmax(0,1fr))}}@media(max-width:600px){#bbReceiptDialog{width:96vw;height:94dvh;max-height:94dvh}#bbReceiptPaper dl{grid-template-columns:1fr}#bbReceiptDialog .bb-receipt-lines table{min-width:540px!important}.bb-receipt-head h2{flex-basis:100%}#bbReceiptDialog .bb-receipt-history table{min-width:560px!important}#bbReceiptDialog .bb-receipt-history th:last-child,#bbReceiptDialog .bb-receipt-history td:last-child{position:sticky;right:0;background:#fff;box-shadow:-3px 0 4px #173b6010}#bbReceiptDialog .bb-receipt-history th:last-child{background:#edf4fa}#bbReceiptPaper{padding:6px}}@media print{body.bb-receipt-print> *:not(#bbReceiptDialog){display:none!important}body.bb-receipt-print{margin:0!important;padding:0!important;background:white!important}body.bb-receipt-print #bbReceiptDialog{display:block!important;position:static!important;inset:auto!important;max-height:none!important;height:auto!important;width:100%!important;margin:0!important;border:0!important;box-shadow:none!important;overflow:visible!important}body.bb-receipt-print #bbReceiptDialog::backdrop{background:transparent!important}body.bb-receipt-print .bb-receipt-shell,body.bb-receipt-print #bbReceiptBody{height:auto!important;max-height:none!important;overflow:visible!important;display:block!important;padding:0!important}body.bb-receipt-print .bb-receipt-head,body.bb-receipt-print #bbReceiptNotice,body.bb-receipt-print #bbReceiptSearch,body.bb-receipt-print #bbReceiptMore{display:none!important}body.bb-receipt-print .bb-receipt-table{overflow:visible!important}body.bb-receipt-print .bb-receipt-table table{min-width:0!important}body.bb-receipt-print tr{break-inside:avoid}body.bb-receipt-print #bbReceiptPaper{width:100%!important;max-width:none!important;padding:0!important}body.bb-receipt-print .bb-receipt-overview{grid-template-columns:minmax(0,1.25fr) minmax(0,1fr)!important}body.bb-receipt-print #bbReceiptPaper dl{grid-template-columns:repeat(2,minmax(0,1fr))!important}body.bb-receipt-print .bb-receipt-lines table{min-width:0!important}body.bb-receipt-print thead{display:table-header-group}body.bb-receipt-print .bb-receipt-overview,body.bb-receipt-print footer{break-inside:avoid}}';
 document.head.append(css);
 $('bbReceiptClose').onclick=close;$('bbReceiptBack').onclick=()=>list(true);$('bbReceiptRefresh').onclick=()=>mode==='detail'?detail(receiptId):list(true);$('bbReceiptMore').onclick=()=>list(false);
 $('bbReceiptSearch').oninput=()=>{clearTimeout(searchTimer);epoch++;searchTimer=setTimeout(()=>list(true),220)};
 $('bbReceiptBody').onclick=e=>{const b=e.target.closest('button[data-receipt-index]');if(b&&valid()){const r=rows[Number(b.dataset.receiptIndex)];if(r)void detail(r.receiptId)}};
 $('bbReceiptPrint').onclick=()=>{if(!valid()||!selected)return;document.body.classList.add('bb-receipt-print');const page=document.createElement('style');page.textContent='@page{size:A4 landscape;margin:10mm}';document.head.append(page);const clean=()=>{document.body.classList.remove('bb-receipt-print');page.remove()};window.addEventListener('afterprint',clean,{once:true});try{window.print()}catch(e){clean();notice(String(e?.message||e))}};
 const pane=document.createElement('section');pane.id='bbTgPane';pane.hidden=true;
 $('bbReceiptNotice').after(pane);
 css.textContent+='#bbTgPane{background:#f0f7ff;padding:12px 16px;overflow:auto;flex:none;max-height:55dvh;border-bottom:1px solid #b7cee6;font-size:14px}#bbTgPane label{display:flex;align-items:center;gap:10px;cursor:pointer;min-height:42px;overflow-wrap:anywhere}#bbTgPane input{width:18px;height:18px;flex:none;margin:0}#bbTgPane small{display:block;margin-bottom:10px}#bbTgPane button{border:1px solid #abc4dd;background:white;color:#16395f;padding:10px 14px;margin-right:8px;border-radius:8px;cursor:pointer}#bbTgPane button:first-of-type{background:#1263ac;color:white}#bbTgPane button:disabled{opacity:.5}';
 $('bbReceiptShare').onclick=()=>window.BBDailyCashMobileAdapter&&location.hostname!=='app.bigbrother.test'?picture(true):chooseTelegram();
 if(!window.BBDailyCashMobileAdapter){
   const save=document.createElement('button');save.textContent='Save to Device';save.hidden=true;
   save.onclick=()=>picture(false);$('bbReceiptPrint').before(save);
   new MutationObserver(()=>{save.hidden=$('bbReceiptPrint').hidden;save.disabled=$('bbReceiptPrint').disabled}).observe($('bbReceiptPrint'),{attributes:true});
 }
 css.textContent+='#bbReceiptPaper .bb-receipt-lines table{font-size:16.8px}#bbReceiptPaper :is(th,td,dd){overflow-wrap:anywhere;white-space:normal} .bb-receipt-head{flex-wrap:wrap}';
 d.addEventListener('cancel',e=>{e.preventDefault();close()});window.addEventListener('storage',()=>{if(d.open&&!valid())close()});
 window.BBClosingReceiptV1={renderPages,showSubmitted:id=>{void detail(String(id||''),true)}};
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',boot,{once:true});else boot();
})();
