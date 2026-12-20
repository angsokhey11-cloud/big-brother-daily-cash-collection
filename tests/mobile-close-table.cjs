// Local, fully mocked browser integration. No external requests.
const {chromium}=require('playwright');
const fs=require('node:fs'), assert=require('node:assert/strict');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME,headless:true,args:['--disable-gpu']});
 try{
 const p=await browser.newPage({viewport:{width:390,height:820},isMobile:true,hasTouch:true});
 const errors=[],writes=[];
 p.on('pageerror',e=>{errors.push(e.message); console.log('ERROR',e.message)});
 p.on('dialog',d=>{console.log('dialog',d.message);d.dismiss()});
 const data=[157.20,26.40,25.80,10,20,15].map((amountPaid,i)=>({
   amountPaid,customer:['សុភាព','សីហា','Ing Ing','Ing Ing','Other','Locked'][i],customerId:'C'+(i===3?2:i),
   invoiceId:'test'+i,invoiceNo:'INV-'+(14180-i),invoiceDate:i===3?'2026-12-15':'2026-12-16',
   locationCode:'KS',salesperson:'LAM SUNLY',salespersonStaffId:i===4?'other':'staff',currency:'USD',paymentMethod:'Cash'
 }));
 await p.route('**/*',r=>{
  const req=r.request(),u=new URL(req.url()),f=u.pathname.split('/').pop();
  if(f==='receivable-file-actions-v1.js'&&process.env.ADAPTER)return r.fulfill({path:process.env.ADAPTER,contentType:'application/javascript'});
  if(['app.bigbrother.test','pwa.test'].includes(u.hostname)&&/^[a-z0-9.-]+\.(html|css|js)$/.test(f)&&fs.existsSync(f))return r.fulfill({path:f});
  if(u.pathname.includes('/rest/v1/rpc/')){
    let response={
      bb_dcc_mobile_access_profile:{locations:[{locationCode:'KS',locationName:'កំពង់ស្ពឺ'}]},
      bb_dcc_mobile_invoice_list:{invoices:data},bb_dcc_mobile_revision:'r',
      bb_dcc_mobile_my_state:{invoiceStates:{test5:{status:'Pending'}}},
      bb_salesman_mobile_deductions_available_v1:{invoiceRefunds:[],customerRefunds:[],expenses:[]},
      bb_admin_salesman_refund_overview_v1:{success:true,rows:[],customerRefunds:[],expenses:[]},
      bb_dcc_mobile_invoice_detail:{invoice:{...data[0],items:[{productName:'Kirisu Milk 830ml',qty:5,unit:'btl'}]}},
      bb_salesman_expense_close_details_v1:[],bb_customer_balance_refund_close_details_v1:[],
      bb_dcc_closing_receipts_v1:{receipts:[{receiptId:'testreceipt',cashCounted:true,salesman:'EAP TI PENG',location:'KP-01',submittedBy:'Test',submittedAt:'2026-12-19T10:15:00Z',method:'Hand Cash to Accountant',salesStatus:'Approved',closingRate:4060,totalUSD:180,totalKHR:1154600,salesCashUSD:180,salesCashKHR:1154600,salesLines:Array.from({length:11},(_,i)=>({invoiceNo:'INV-'+(10708+i),customer:'Bridge Coffee',date:'2026-12-16',currency:i?'USD':'KHR',amount:i?18:1154600}))}],success:true},
      bb_sales_support_ar_cash_candidates_v1:{success:true,invoices:[{...data[0],invoiceId:'AR',outstanding:5}]},
      bb_dcc_mobile_create_request:{success:true,closeId:'testreceipt'}
    }[f];
    if(f==='bb_dcc_mobile_create_request')writes.push(req.postDataJSON().p_payload);
    if(response!==undefined)return r.fulfill({json:response,headers:{'Access-Control-Allow-Origin':'*'}});
  }
  return r.abort();
 });
 await p.addInitScript(()=>localStorage.setItem('BB_SUPABASE_DEV_SESSION_V1',JSON.stringify({access_token:'test',user:{id:'test'}})));
 await p.goto('https://app.bigbrother.test/mobile.html?embed=1');
 p.setDefaultTimeout(3500);
 await p.waitForSelector('#summaryBody .select-box');
 const click=s=>p.locator(s).first().click(),val=s=>p.locator(s).textContent();
 assert.equal(await p.locator('.cards').isVisible(),false);
 assert(await p.locator('#bbClosingReceiptsBtn').isVisible());
 await click('#checkAllPage');
 assert.equal(await val('#selectedInvoicesCount'),'4');
 if(process.env.SHOTS)await p.screenshot({path:'/tmp/main.png'});
 await click('#batchRequestBtn');
 await p.waitForFunction(()=>window.BBCashDeductionsReady());
 assert.equal(await p.locator('#cashRequestList tr').count(),3);
 await click('#cashRequestList button[aria-expanded]');
 await click('.mc-child:last-child input');
 assert.equal(await val('#closeExpectedUSD'),'$209.40');
 assert.equal(await val('#closeSelectedCount'),'3 selected');
 assert(await p.locator('#sendCashRequestBtn').isDisabled());
 for(const width of [320,360,390,768,844]){
  await p.setViewportSize({width,height:width===844?390:750});
  const sizes=await p.evaluate(()=>['.close-workspace','.close-list-wrap','.close-right'].map(s=>{const e=document.querySelector(s);return e.scrollWidth-e.clientWidth}));
  console.log(width,sizes);
  assert(sizes[0]<=1&&sizes[2]<=1);
  if(width===390 && process.env.SHOTS)await p.screenshot({path:'/tmp/close.png'});
 }
 await click('#closeCheckAllPage');
 assert.equal(await val('#closeSelectedCount'),'4 selected');
 await click('#closeCheckAllPage');
 assert(await p.locator('#sendCashRequestBtn').isDisabled());
 await click('#closeCheckAllPage');
 await click('.mc-child:last-child input');
 await click('#cashRequestList .mc-eye');
 assert(await p.locator('#previewOverlay').isVisible());
 await p.setViewportSize({width:375,height:750});
 await p.waitForSelector('#previewBody .product-chip');
 if(process.env.SHOTS)await p.screenshot({path:'/tmp/prev.png'});
 await p.evaluate(()=>closePreview());
 await p.selectOption('#closeMethod','Deposit to Company Bank');
 assert(await p.locator('#closeTransactionId').isVisible());
 await p.selectOption('#closeMethod','Hand Cash to Accountant');
 await p.fill('#actualCashUSD','209.40');
 assert(await p.locator('#sendCashRequestBtn').isEnabled());
 if(process.env.SHOTS){await p.setViewportSize({width:360,height:750});await p.locator('#sendCashRequestBtn').scrollIntoViewIfNeeded();await p.screenshot({path:'/tmp/count.png'})}
 await click('#sendCashRequestBtn');
 await p.waitForSelector('#cashRequestOverlay',{state:'hidden'});
 assert.deepEqual(writes.map(w=>w.invoiceIds),[['test0','test1','test2']]);
 await p.waitForSelector('#bbReceiptPaper');
 assert(await p.locator('#bbReceiptDialog.mc-wide').count());
 if(process.env.SHOTS)await p.screenshot({path:'/tmp/rotated.png'});
 await p.setViewportSize({width:750,height:375});
 if(process.env.SHOTS)await p.screenshot({path:'/tmp/wide.png'});
 await p.evaluate(real=>{
   window.BBNativeFiles={postMessage(raw){
     const m=JSON.parse(raw);window.saved=m;
     this.onmessage({data:JSON.stringify({requestId:m.requestId,ok:true})});
   }};
   if(!real)window.BBARFileActionsV1={isNative:()=>true,save:async f=>{
     window.saved={action:'save',files:[{type:f.type,data:await f.text()}]};return 'native';
   }};
 },!!process.env.ADAPTER);
 await click('#mcSaveReceipt');
 await p.waitForFunction(()=>window.saved?.files[0].data.length>5000);
 assert(await p.evaluate(()=>saved.action==='save'&&saved.files.length===1&&saved.files[0].type==='image/png'));
 if(process.env.ADAPTER)assert(await p.evaluate(()=>saved.files[0].data.startsWith('iVBORw0KGgo')));
 await click('#bbReceiptClose');
 await p.setViewportSize({width:360,height:750});
 await click('#bbClosingReceiptsBtn');
 await p.waitForSelector('.bb-receipt-view');
 assert.equal(await p.locator('#bbReceiptDialog.mc-wide').count(),0);
 assert.equal(await p.locator('#mcRotate').isVisible(),false);
 assert(await p.evaluate(()=>bbReceiptBody.scrollWidth<=bbReceiptBody.clientWidth&&document.querySelector('.bb-receipt-view').getBoundingClientRect().right<=360));
 await click('.bb-receipt-view');
 await p.waitForSelector('#bbReceiptDialog.mc-wide');
 await click('#bbReceiptBack');
 await p.waitForSelector('.bb-receipt-view');
 assert.equal(await p.locator('#bbReceiptDialog.mc-wide').count(),0);
 await click('#bbReceiptClose');
 await click('#bbArSelectBtn');
 await click('#bbArRows input[type=checkbox]');
 await click('#bbArPickerDone');
 await click('#checkAllPage');
 await click('#batchRequestBtn');
 await p.waitForFunction(()=>window.BBCashDeductionsReady());
 assert.equal(await val('#closeExpectedUSD'),'$224.40');
 await p.evaluate(()=>{closeCashRequest();clearSelection();
   allInvoices=Array.from({length:23},(_,i)=>({...allInvoices[0],invoiceId:'B'+i,customerId:'X'+i,invoiceNo:'B'+i}));
   buildGroups();
 });
 await click('#checkAllPage');
 await p.evaluate(()=>setMainPage(2));
 await click('#checkAllPage');
 assert.equal(await val('#selectedInvoicesCount'),'23');
 await click('#batchRequestBtn');
 await p.evaluate(()=>setClosePage(2));
 assert.equal(await p.locator('#cashRequestList tr').count(),3);
 await click('#closeCheckAllPage');
 assert.equal(await val('#closeSelectedCount'),'20 selected');
 assert.equal(writes.length,1);
 await p.goto('https://pwa.test/mobile.html?embed=1');
 await click('#bbClosingReceiptsBtn');
 await click('.bb-receipt-view');
 await p.waitForSelector('#bbReceiptPaper');
 const [download]=await Promise.all([p.waitForEvent('download'),click('#mcSaveReceipt')]);
 assert(download.suggestedFilename().endsWith('.png'));
 if(process.env.SHOTS)await download.saveAs('/tmp/saved.png');
 await p.evaluate(()=>{const t=document.querySelector('.bb-receipt-lines tbody');for(let i=0;i<36;i++)t.append(t.rows[0].cloneNode(true))});
 await click('#mcSaveReceipt');
 await p.waitForSelector('#mcSavedPages a:nth-child(3)');
 assert.deepEqual(errors,[]);
 console.log('PASS selection scope, customer grouping, individual selection, zero guard, preview, bank fields, totals and submission IDs');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
