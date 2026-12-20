/* BIG BROTHER — Daily Cash Collection Mobile UI V1 */
(function(){
'use strict';
const $=id=>document.getElementById(id);
function ready(fn){if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',fn,{once:true});else fn()}
function setup(){
  const filters=document.querySelector('.filters');
  const cards=document.querySelector('.cards');
  if(!filters||!cards)return;

  if(!document.getElementById('bbDccMobileHead')){
    const head=document.createElement('div');
    head.id='bbDccMobileHead';
    head.className='bb-mobile-head';
    head.innerHTML='<strong>Daily Cash Collection</strong><button type="button" data-bb-filter>☷ Filters</button><button type="button" class="bb-refresh" data-bb-refresh>↻</button>';
    cards.parentNode.insertBefore(head,cards);
    head.querySelector('[data-bb-refresh]').onclick=()=>$('refreshBtn')?.click();
  }

  let backdrop=document.getElementById('bbDccFilterBackdrop');
  if(!backdrop){backdrop=document.createElement('div');backdrop.id='bbDccFilterBackdrop';backdrop.className='bb-filter-backdrop';document.body.appendChild(backdrop)}

  if(!filters.querySelector('.bb-filter-title')){
    const title=document.createElement('div');title.className='bb-filter-title';title.innerHTML='<strong>Filter Cash Invoices</strong><button type="button" aria-label="Close">×</button>';filters.insertBefore(title,filters.firstChild);
    title.querySelector('button').onclick=closeFilters;
  }

  const fieldDefs=[['dateFrom','From Date'],['dateTo','To Date'],['locationFilter','Location']];
  fieldDefs.forEach(([id,label])=>{
    const el=$(id);if(!el||el.parentElement?.classList.contains('bb-filter-field'))return;
    const wrap=document.createElement('div');wrap.className='bb-filter-field';
    const lab=document.createElement('label');lab.textContent=label;
    el.parentNode.insertBefore(wrap,el);wrap.appendChild(lab);wrap.appendChild(el);
  });

  if(!filters.querySelector('.bb-filter-actions')){
    const clearBtn=[...filters.children].find(x=>x.tagName==='BUTTON'&&/clear/i.test(x.textContent||''));
    const refreshBtn=$('refreshBtn');
    const actions=document.createElement('div');actions.className='bb-filter-actions';
    if(clearBtn)actions.appendChild(clearBtn);
    if(refreshBtn)actions.appendChild(refreshBtn);
    const done=document.createElement('button');done.type='button';done.className='btn primary';done.textContent='Done';done.onclick=closeFilters;actions.appendChild(done);
    filters.appendChild(actions);
  }

  document.querySelector('[data-bb-filter]').onclick=openFilters;
  backdrop.onclick=closeFilters;

  const body=$('summaryBody');
  if(body&&!body.dataset.bbObserved){
    body.dataset.bbObserved='1';
    const polish=()=>body.querySelectorAll(':scope>tr').forEach(tr=>tr.classList.toggle('bb-empty-row',!!tr.querySelector('td.empty')));
    new MutationObserver(polish).observe(body,{childList:true,subtree:true});polish();
  }
}
function openFilters(){document.querySelector('.filters')?.classList.add('bb-mobile-open');$('bbDccFilterBackdrop')?.classList.add('show')}
function closeFilters(){document.querySelector('.filters')?.classList.remove('bb-mobile-open');$('bbDccFilterBackdrop')?.classList.remove('show')}
ready(()=>{setup();setTimeout(setup,250);setTimeout(setup,900)});
})();

// Mobile layout only. Keep exact invoice keys for every selection and write.
(function(){
'use strict';
const el=id=>document.getElementById(id);
const make=(tag,cls,text)=>{
  const node=document.createElement(tag);
  node.className=cls;
  if(text!==undefined)node.textContent=text;
  return node;
};
const overlay=el('cashRequestOverlay'), body=el('cashRequestList');
const bar=document.querySelector('.requestbar');
if(!overlay||!body||!bar)return;
const list=el('summaryBody').closest('.tablewrap');
const selectBar=make('div','mc-select');
const label=make('label','mc-check');
const scope=make('small','mc-scope');
label.append(el('checkAllPage'),'Select all on page');
selectBar.append(label,scope);
list.before(selectBar);
list.parentElement.append(bar);
const ar=el('bbArMainPanel');
if(ar){
  const help=make('details','mc-help');
  help.append(make('summary','','About old A/R cash'),...ar.querySelectorAll(':scope>.bb-ar-small:not(#bbArSelectionCount)'));
  ar.prepend(el('bbArMainTotals'));
  ar.append(help);
}
const oldSignature=window.selectionSignature;
window.selectionSignature=g=>JSON.stringify([oldSignature(g),String(g.invoices[0]?.salespersonStaffId||'').trim()]);
const oldRender=window.renderGroups;
window.renderGroups=function(){
  oldRender();
  const eligible=currentMainPageGroups().filter(g=>groupAvailableInvoices(g).length);
  const sig=currentSelectionSignature()||(eligible.length?selectionSignature(eligible[0]):'');
  const subset=eligible.filter(g=>selectionSignature(g)===sig);
  const count=subset.filter(g=>selectedGroups.has(g.key)).length;
  const check=el('checkAllPage');
  check.disabled=!subset.length;
  check.checked=!!count&&count===subset.length;
  check.indeterminate=count>0&&count<subset.length;
  scope.textContent=subset.length?subset[0].salesman+' · '+subset[0].locationName+' · '+count+'/'+subset.length:'No eligible invoices';
};
const head=body.closest('table').tHead;
head.innerHTML='<tr><th aria-label="Select"></th><th>Customer</th><th>Invoice</th><th>USD</th><th>KHR</th><th aria-label="Preview"></th></tr>';
el('closeCheckAllPage').nextElementSibling.textContent='Select all on page';
const workspace=overlay.querySelector('.close-workspace');
const right=overlay.querySelector('.close-right');
const metrics=right.querySelector('.close-metrics');
const note=el('cashRequestNote').closest('.field');
const optional=make('details','mc-note');
optional.append(make('summary','','Add note'),note);
metrics.classList.add('mc-results');
el('cashRequestError').before(optional,metrics);
const box=el('bbSalesmanRefundBox');
const deductions=make('details','mc-deductions');
const status=make('span','');
if(box){
  const title=make('summary','','Refunds & deductions');
  title.append(status);
  deductions.append(title,box);
  el('closeMethod').closest('.field').before(deductions);
}
const send=el('sendCashRequestBtn');
const submit=window.sendCashRequest;
let sending=false;
window.sendCashRequest=async function(){
  if(sending||!requestGroups.length)return;
  if(requestGroups.some(g=>!groupAvailableInvoices(g).length))return alert('Selection changed. Refresh the list before closing.');
  sending=true;
  workspace.inert=true;
  try{await submit();}
  finally{
    sending=false;
    workspace.inert=false;
    if(!overlay.classList.contains('hidden'))recalculateClose();
  }
};
const calculate=window.recalculateClose;
window.recalculateClose=function(...args){
  const result=calculate(...args);
  const available=box?.querySelectorAll('input[type=checkbox]').length||0;
  const picked=box?.querySelectorAll('input:checked').length||0;
  status.textContent=window.BBCashDeductionsReady?.()?(available?picked+' / '+available:'None'):'Check list';
  if(result.blockReason && box && window.BBCashDeductionsReady?.() && picked)deductions.open=true;
  send.disabled=sending||!requestGroups.length||!result.matched;
  return result;
};

// Group the review table before pagination. Never merge customers by display name.
let pool=[],customers=[],pageRows=[],expanded=new Set(),picked=new Set();
const open=window.openCashRequest;
window.openCashRequest=function(...args){
  pool=[];customers=[];expanded.clear();picked.clear();
  optional.open=false;deductions.open=false;
  const result=open(...args);
  workspace.scrollTop=0;
  return result;
};
function initialise(){
  pool=closeSelectedRows();
  const byCustomer=new Map();
  for(const row of pool){
    const id=String(row.inv.customerId||'').trim();
    const key=id?'customer:'+id:'invoice:'+row.key;
    if(!byCustomer.has(key))byCustomer.set(key,[]);
    byCustomer.get(key).push(row);
    picked.add(row.key);
  }
  customers=[...byCustomer.values()];
}
function change(rows,checked){
  if(sending)return;
  // Single-invoice previews can be opened over another salesman's selection.
  const prior=currentSelectionSignature();
  const independent=prior && prior!==selectionSignature(pool[0].g);
  for(const row of rows){
    if(checked&&invoiceCanRequest(row.inv)){
      picked.add(row.key);if(!independent)selectedGroups.add(row.key);
    }else{
      picked.delete(row.key);selectedGroups.delete(row.key);
    }
  }
  requestGroups=pool.filter(row=>picked.has(row.key)).map(row=>row.g);
  renderGroups();
  renderCloseSelectedPage();
}
function checkState(input,rows){
  const n=rows.filter(r=>picked.has(r.key)).length;
  input.checked=n>0&&n===rows.length;
  input.indeterminate=n>0&&n<rows.length;
}
function rowView(rows,child=false){
  const first=rows[0], inv=first.inv, multiple=rows.length>1;
  const tr=make('tr',child?'mc-child':'');
  const cell=(text,cls='')=>{const td=make('td',cls,text);tr.append(td);return td;};
  if(!rows.some(r=>picked.has(r.key)))tr.classList.add('mc-unchecked');
  const check=make('input','select-box');
  check.type='checkbox';check.setAttribute('aria-label','Select '+(multiple?inv.customer:inv.invoiceNo));
  checkState(check,rows);
  check.onchange=()=>change(rows,check.checked);
  cell().append(check);
  const name=cell(child?dailyCashSummaryDate(inv.invoiceDate):inv.customer||'—','mc-name');
  name.title=name.textContent;
  const included=rows.filter(r=>picked.has(r.key));
  const invoice=cell(multiple?(included.length===rows.length?rows.length:included.length+'/'+rows.length)+' invoices':inv.invoiceNo||'—');
  const sum=currency=>(multiple?included:rows).reduce((n,r)=>n+(String(r.inv.currency||'USD').toUpperCase()===currency?num(r.inv.amountPaid):0),0);
  cell(usd(sum('USD')).replace('$',''),'mc-money');
  cell(khr(sum('KHR')).replace('៛',''),'mc-money');
  const action=make('button','mc-eye');
  action.type='button';
  if(multiple){
    const shown=expanded.has(first.key);
    action.textContent=shown?'−':'+';
    action.setAttribute('aria-expanded',String(shown));
    action.setAttribute('aria-label','Invoices for '+inv.customer);
    action.onclick=()=>{if(shown)expanded.delete(first.key);else expanded.add(first.key);renderCloseSelectedPage();};
    invoice.onclick=()=>action.click();
  }else{
    action.setAttribute('aria-label','Preview '+inv.invoiceNo);
    action.innerHTML='<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M2 12Q12 -3 22 12Q12 27 2 12Z"/><circle cx="12" cy="12" r="3"/></svg>';
    action.onclick=()=>openPreview(first.key);
    name.onclick=action.onclick;
  }
  cell().append(action);
  body.append(tr);
}
window.toggleCloseCheckAllPage=checked=>change(pageRows,checked);
window.setClosePage=function(page){
  closePage=Math.min(Math.max(1,page),Math.max(1,Math.ceil(customers.length/CLOSE_PAGE_SIZE)));
  renderCloseSelectedPage();body.closest('.close-list-wrap').scrollTop=0;
};
window.renderCloseSelectedPage=function(){
  if(!pool.length)initialise();
  if(!pool.length)return;
  const start=(closePage-1)*CLOSE_PAGE_SIZE;
  const page=customers.slice(start,start+CLOSE_PAGE_SIZE);
  pageRows=page.flat();
  body.replaceChildren();
  for(const rows of page){
    rowView(rows);
    if(rows.length>1&&expanded.has(rows[0].key))rows.forEach(r=>rowView([r],true));
  }
  const g=pool[0].g;
  const dates=(requestGroups.length?requestGroups:pool.map(r=>r.g)).map(x=>x.saleDate).filter(Boolean).sort();
  const range=dates.length?dailyCashSummaryDate(dates[0])+(dates[0]===dates.at(-1)?'':' – '+dailyCashSummaryDate(dates.at(-1))):'';
  el('cashRequestInfo').textContent=[g.salesman,g.locationName,range].filter(Boolean).join(' · ');
  el('closeSelectedCount').textContent=picked.size+' selected';
  checkState(el('closeCheckAllPage'),pageRows);
  el('closePageInfo').textContent=(start+1)+'–'+(start+page.length)+' of '+customers.length+' customers';
  const pager=el('closePagination');
  pager.replaceChildren();
  if(customers.length>CLOSE_PAGE_SIZE){
    for(const step of [-1,1]){
      const btn=make('button','page-btn',step<0?'‹':'›');
      btn.disabled=step<0?closePage===1:start+page.length>=customers.length;
      btn.onclick=()=>setClosePage(closePage+step);
      pager.append(btn);
    }
  }
  recalculateClose();
};
const close=window.closeCashRequest;
window.closeCashRequest=function(){close();updateSelectedSummary();};
renderGroups();
})();

// Mobile receipt viewer. A portrait browser may refuse orientation locking.
(function(){
'use strict';
const $=id=>document.getElementById(id);
const preview=$('previewBody');
function labelPreview(){
  const labels=['Invoice','Customer','Products','Payment','Currency','Exchange rate','Cash collected','Status'];
  for(const tr of preview.rows)Array.from(tr.cells).forEach((cell,i)=>cell.dataset.label=labels[i]);
  $('previewOverlay').querySelector('.modal').scrollTop=0;
}
new MutationObserver(labelPreview).observe(preview,{childList:true});
function boot(){
 const dialog=$('bbReceiptDialog');
 if(!dialog)return;
 const body=$('bbReceiptBody'),save=document.createElement('button');
 save.type='button';save.id='mcSaveReceipt';save.textContent='Save to Device';save.hidden=true;
 $('bbReceiptPrint').before(save);
 $('bbReceiptPrint').textContent='Print / PDF';
 $('bbReceiptShare').textContent='Share';
 const rotate=document.createElement('button');
 rotate.hidden=true;rotate.type='button';rotate.id='mcRotate';rotate.textContent='↻';rotate.title='Toggle landscape';
 rotate.setAttribute('aria-label','Toggle landscape');
 $('bbReceiptClose').before(rotate);
 let locked=false,generation=0,urls=[],saving=false;
 const orientation=screen.orientation;
 function release(){
   generation++;
   if(locked)orientation.unlock?.();
   locked=false;
   dialog.classList.remove('mc-wide');
 }
 async function landscape(){
   dialog.classList.add('mc-wide');
   const seq=++generation;
   if(!orientation?.lock)return;
   try{
     await orientation.lock('landscape');
     if(seq===generation&&dialog.open)locked=true;
     else if(!dialog.classList.contains('mc-wide'))orientation.unlock?.();
   }catch(_){/* CSS rotation keeps the full table visible in portrait. */}
 }
 rotate.onclick=()=>dialog.classList.contains('mc-wide')?release():landscape();
 function cleanup(){
   for(const url of urls)URL.revokeObjectURL(url);
   urls=[];$('mcSavedPages')?.remove();
 }
 let viewing=false;
 function updateView(){
   const detail=!!(dialog.open&&body.querySelector('#bbReceiptPaper'));
   save.hidden=rotate.hidden=!detail;
   if(viewing!==detail){
     viewing=detail;
     if(detail)landscape();else release();
   }
   cleanup();body.scrollTop=0;
 }
 const observer=new MutationObserver(updateView);
 observer.observe(dialog,{attributes:true,attributeFilter:['open']});
 observer.observe(body,{childList:true});
 window.addEventListener('pagehide',release);
 updateView();
 function notice(s){$('bbReceiptNotice').textContent=s}
 const native=location.hostname==='app.bigbrother.test';
 async function bridge(){
   if(!window.BBARFileActionsV1)await new Promise((resolve,reject)=>{
     const script=document.createElement('script');
     script.src='/big-brother-ar/receivable-file-actions-v1.js';
     script.onload=resolve;script.onerror=()=>reject(Error('Android save service unavailable.'));
     document.head.append(script);
   });
   if(!window.BBARFileActionsV1?.isNative())throw Error('Reopen BIG BROTHER Mobile to save.');
   return window.BBARFileActionsV1;
 }
 save.onclick=async()=>{
   const paper=$('bbReceiptPaper');
   if(!paper||saving||!dialog.open)return;
   saving=true;save.disabled=true;cleanup();
   const current=()=>dialog.open&&paper===$('bbReceiptPaper');
   try{
     notice('Preparing receipt…');
     const service=native?await bridge():null;
     await document.fonts.ready;
     if(!current())return;
     const id=paper.querySelector('dd').textContent.replace(/[^a-zA-Z0-9_-]/g,'_');
     const files=await renderPages(paper,id);
     if(!current())return;
     if(service){
       const choose=async file=>{
         if(!current())return;
         notice('Choose a folder and tap Save in Android.');
         try{
           if(!service.isNative()||await service.save(file)!=='native')throw Error('Android file picker unavailable.');
         }catch(error){if(current())notice('Could not open Save. '+error.message)}
       };
       if(files.length===1)await choose(files[0]);
       else{
         const pages=document.createElement('div');pages.id='mcSavedPages';
         files.forEach((file,i)=>{
           const btn=document.createElement('button');btn.type='button';
           btn.textContent='Save page '+(i+1);
           btn.onclick=async()=>{btn.disabled=true;try{await choose(file)}finally{btn.disabled=false}};
           pages.append(btn);
         });
         body.before(pages);notice('Choose each PNG page to save separately.');
       }
     }else{
       const links=document.createElement('div');links.id='mcSavedPages';
       for(const file of files){
         const link=document.createElement('a');
         link.href=URL.createObjectURL(file);urls.push(link.href);
         link.download=file.name;link.textContent='Page '+(links.children.length+1);
         links.append(link);
       }
       body.before(links);
       if(files.length===1){links.firstChild.click();notice('PNG download requested. Tap Page 1 to download again.');}
       else notice('Download each PNG page below or use Print / PDF for one file.');
     }
   }catch(error){if(current())notice('Could not save receipt. '+error.message)}
   finally{saving=false;save.disabled=false;}
 };
}
// Draw from the loaded receipt, including rows outside the visible viewport.
// Paginate at row boundaries and repeat the heading on continuation pages.
async function renderPages(paper,id){
 const width=1680,height=1188,margin=54,inner=width-2*margin;
 const canvas=document.createElement('canvas');canvas.width=width;canvas.height=height;
 const c=canvas.getContext('2d'),files=[];
 const font=(size,bold)=>{c.font=(bold?'700 ':'400 ')+size+'px BBInter,BBKhmer,Arial,"Noto Sans Khmer",sans-serif'};
 const ink='#153454',blue='#1255a0';
 function text(s,x,y,size=19,bold=false,color=ink,align='left'){
   font(size,bold);c.fillStyle=color;c.textAlign=align;c.fillText(s,x,y);
 }
 function rect(y,h,color){c.fillStyle=color;c.fillRect(margin,y,inner,h)}
 function lines(s,w){
   let result=[],line='';
   const parts=String(s).split(/(\s+)/);
   for(const part of parts){
     if(c.measureText(line+part).width>w&&line){result.push(line.trim());line='';}
     if(c.measureText(part).width<=w)line+=part;
     else for(const ch of Array.from(part)){
       if(c.measureText(line+ch).width>w){result.push(line);line='';}
       line+=ch;
     }
   }
   return [...result,line.trim()];
 }
 let y;
 function start(){
   c.fillStyle='white';c.fillRect(0,0,width,height);
   text('BIG BROTHER',margin,65,32,true,blue);
   text('CASH COLLECTION CLOSING RECEIPT',width-margin,65,26,true,ink,'right');
   rect(84,3,blue);y=106;
 }
 async function finish(){
   rect(height-63,2,'#c9daeb');
   text(id,margin,height-27,17,true);
   text('Page '+(files.length+1),width-margin,height-27,17,false,ink,'right');
   const blob=await new Promise(resolve=>canvas.toBlob(resolve,'image/png'));
   if(!blob)throw Error('Could not create PNG.');
   files.push(new File([blob],'BIG-BROTHER-'+id+'-'+String(files.length+1).padStart(2,'0')+'.png',{type:'image/png'}));
 }
 async function space(h){
   if(y+h>height-78){await finish();start();return true}
   return false;
 }
 async function paragraph(s,bold=false){
   font(19,bold);
   for(const line of lines(s,inner-32)){
     await space(34);text(line,margin+12,y+23,19,bold);y+=34;
   }
 }
 start();
 const groups=Array.from(paper.querySelectorAll('dl>div'));
 for(let i=0;i<groups.length;i+=2){
   font(19,true);
   const pair=groups.slice(i,i+2).map(group=>({
     label:group.querySelector('dt').textContent,
     parts:lines(group.querySelector('dd').textContent,inner/2-224)
   }));
   const h=Math.max(...pair.map(g=>g.parts.length))*32;
   await space(h);
   pair.forEach(({label,parts},j)=>{
     const x=margin+j*inner/2;
     text(label,x+12,y+22,18,false,'#53708b');
     parts.forEach((line,k)=>text(line,x+205,y+22+k*32,19,true));
   });
   y+=h;
 }
 const total=paper.querySelector('.bb-receipt-total');
 await space(84);y+=10;rect(y,68,'#e7f4ff');
 text(total.querySelector('strong').textContent,margin+14,y+43,22,true);
 total.querySelectorAll('.bb-receipt-amounts>div').forEach((d,i)=>text(d.querySelector('small').textContent+'  '+d.querySelector('b').textContent,margin+inner*(i?0.98:0.67),y+43,24,true,blue,'right'));
 y+=80;
 await paragraph(Array.from(total.querySelectorAll('.bb-receipt-splits span'),span=>span.textContent).join('      •      '));
 for(const table of paper.querySelectorAll('.bb-receipt-lines table')){
   const title=table.parentElement.previousElementSibling.textContent;
   const weights=({4:[20,39,17,24],6:[5,16,33,16,14,16],7:[5,14,23,14,17,13,14]})[table.rows[0].cells.length];
   if(!weights)throw Error('Unsupported table. Use Print / PDF.');
   const layout=Array.from(table.rows,row=>{
     let pos=0;const bold=row.cells[0].tagName==='TH';font(18,bold);
     const cells=Array.from(row.cells,td=>{
       const w=weights.slice(pos,pos+td.colSpan).reduce((a,b)=>a+b,0)*inner/100;pos+=td.colSpan;
       return {w,right:td.classList.contains('bb-receipt-money'),parts:lines(td.innerText||td.textContent,w-24)};
     });
     return {cells,bold,h:Math.max(...cells.map(x=>x.parts.length))*31+7};
   });
   function draw(row,i){
     let x=margin;rect(y,row.h,row.bold?'#deecfb':i%2?'#f4f8fd':'#ffffff');
     for(const cell of row.cells){
       cell.parts.forEach((s,j)=>text(s,x+(cell.right?cell.w-12:12),y+25+j*31,18,row.bold,ink,cell.right?'right':'left'));
       x+=cell.w;
     }
     y+=row.h;
   }
   function heading(){text(title,margin+8,y+34,22,true,blue);y+=50;draw(layout[0],0)}
   await space(50+layout[0].h+layout[1].h);heading();
   for(let i=1;i<layout.length;i++){
     if(await space(layout[i].h))heading();
     if(y+layout[i].h>height-78)throw Error('A row exceeds the page. Use Print / PDF.');
     draw(layout[i],i);
   }
 }
 y+=12;
 for(const note of paper.querySelectorAll('.bb-receipt-note'))await paragraph(note.textContent);
 await space(90);y+=60;
 paper.querySelectorAll('footer div').forEach((div,i)=>{
   const x=margin+inner*(i?0.75:0.25);
   c.fillStyle='#91a9c1';c.fillRect(x-235,y,470,2);
   text(div.textContent,x,y+26,17,false,ink,'center');
 });
 await finish();canvas.width=0;return files;
}
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',boot,{once:true});else boot();
})();
