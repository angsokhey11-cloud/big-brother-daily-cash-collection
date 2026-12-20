const { chromium } = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');

async function main() {
 const browser = await chromium.launch({headless:true});
 try {
  for (const mobile of [false,true]) {
   const page = await browser.newPage({viewport: mobile ? {width:390,height:844} : {width:1280,height:900}});
   const errors=[];page.on('pageerror',e=>errors.push(e.message));
   await page.route('**/*',route=>route.abort());
   const original=fs.readFileSync('legacy-google-v4.7.html','utf8');
   await page.setContent(original.replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi,''));
   await page.evaluate(mobile=>{
    const selected=[{invoiceId:'TEST-INVOICE',locationCode:'TEST-01',salespersonStaffId:'TEST-SALE',currency:'KHR',amountPaid:400000,exchangeRate:4000}];
    window.selectedCloseInvoices=()=>selected;
    window.openCashRequest=()=>document.getElementById('cashRequestOverlay').classList.remove('hidden');
    window.expectedCloseUSD=()=>100;
    window.recalculateClose=()=>{const net=window.expectedCloseUSD();document.getElementById('closeExpectedUSD').textContent=Number.isFinite(net)?'$'+net.toFixed(2):'—';return {expected:net,matched:false};};
    window.posts=[];window.apiPost=async p=>{window.posts.push(p);return {success:true}};
    window.requests=[];window.failLookup=false;window.delayed=[];
    const refunds=[{refundId:'R1',invoiceNo:'INV-1',amountUSD:5}];
    const expenses=[{expenseId:'EXP1',description:'Fuel',date:'2026-12-19',currency:'USD',amount:10,amountUSD:10}];
    const customerRefunds=[{refundId:'CBR1',customer:'Customer',date:'2026-12-19',currency:'KHR',amount:40000}];
    const adapter={rpc(name,args){window.requests.push({name,args});return new Promise((resolve,reject)=>window.delayed.push(()=>window.failLookup?reject(Error('Synthetic connection failure')):resolve(name==='bb_salesman_mobile_deductions_available_v1'?{invoiceRefunds:refunds,expenses,customerRefunds}:name.includes('invoice_refunds')?refunds:name.includes('expense')?expenses:customerRefunds)));}};
    window[mobile?'BBDailyCashMobileAdapter':'BBDailyCashAdapter']=adapter;
   },mobile);
   if(mobile)await page.addStyleTag({path:'mobile-daily-cash.css'});
   await page.addScriptTag({path:'admin-close-salesman-refunds-v1.js'});
   await page.evaluate(()=>window.openCashRequest());
   assert.equal(await page.evaluate(()=>window.BBCashDeductionsReady()),false);
   assert.match(await page.evaluate(async()=>{try{await window.apiPost({action:'dccCreateRequest',requestData:'{}'});return 'allowed'}catch(e){return e.message}}),/not ready/);
   await page.evaluate(()=>window.delayed.splice(0).forEach(f=>f()));
   await page.waitForFunction(()=>window.BBCashDeductionsReady());
   await page.locator('#closingRate').fill('4000');
   for(const id of ['bbRefundChoices','bbExpenseChoices','bbCustomerRefundChoices'])await page.locator('#'+id+' input').check();
   assert.equal(await page.locator('#bbRefundNet').textContent(),'$75.00');
   assert.equal(await page.evaluate(()=>window.expectedCloseUSD()),75);
   await page.locator('#closingRate').fill('');
   assert.equal(await page.evaluate(()=>Number.isFinite(window.expectedCloseUSD())),false);
   await page.locator('#closingRate').fill('4000');
   await page.locator('#bbExpenseChoices input').uncheck();
   assert.equal(await page.locator('#bbRefundNet').textContent(),'$85.00');
   await page.locator('#bbExpenseChoices input').check();
   await page.evaluate(()=>window.apiPost({action:'dccCreateRequest',requestData:JSON.stringify({invoiceIds:['TEST-INVOICE']})}));
   const posted=JSON.parse(await page.evaluate(()=>window.posts[0].requestData));
   assert.deepEqual(posted.refundIds,['R1']);assert.deepEqual(posted.expenseIds,['EXP1']);assert.deepEqual(posted.customerRefundIds,['CBR1']);
   assert.equal(await page.evaluate(()=>window.requests.length),mobile?1:3);
   await page.evaluate(()=>{window.failLookup=true;window.openCashRequest();window.delayed.splice(0).forEach(f=>f());});
   await page.waitForFunction(()=>document.querySelector('#bbExpenseChoices').textContent.includes('unavailable'));
   assert.equal(await page.evaluate(()=>window.BBCashDeductionsReady()),false);
   assert.deepEqual(errors,[]);
   console.log((mobile?'Mobile':'Desktop')+' Chromium deduction panel: PASS');
   await page.close();
  }
 }finally{await browser.close()}
}
main().catch(e=>{console.error(e);process.exitCode=1});
