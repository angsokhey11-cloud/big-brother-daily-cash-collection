import { withSupabase } from "npm:@supabase/server@1.5.3";

const fail=(message:string,status=400)=>Response.json({success:false,message},{status});

function sellDates(values:string[]){
 const ds=values.map(d=>String(d||"").slice(0,10)).filter(d=>/^\d{4}-\d{2}-\d{2}$/.test(d)).sort();
 const show=(s:string)=>s.slice(8)+"-"+("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split(" ")[Number(s.slice(5,7))-1])+"-"+s.slice(0,4);
 return ds.length?show(ds[0])+(ds[0]!==ds[ds.length-1]?" to "+show(ds[ds.length-1]):""):"Unavailable";
}
function usd(n:number){return "$"+Number(n).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2})}
function khr(n:number){return Number(n).toLocaleString("en-US",{maximumFractionDigits:0})+"៛"}
function titleEntity(caption:string){return JSON.stringify([{type:"bold",offset:0,length:caption.split("\n")[0].length}])}

export default {
 fetch:withSupabase({auth:"user"},async(req,ctx)=>{
   if(req.method!=="POST")return fail("POST required",405);
   if(Number(req.headers.get("content-length"))>8500000)return fail("Picture too large",413);
   try{
     const form=await req.formData(),id=String(form.get("receiptId")||"");
     if(!id||id.length>100)return fail("Invalid receipt");
     const user=ctx.supabase,db=ctx.supabaseAdmin;
     const {data,error}=await user.rpc("bb_dcc_closing_receipts_v1",{p_receipt_id:id,p_query:"",p_offset:0});
     const receipt=data?.receipts?.find((r:{receiptId:string})=>r.receiptId===id);
     if(error||!receipt)return fail("Receipt unavailable or access denied.",403);
     const {data:profile}=await user.rpc("bb_current_access_profile");
     const staff=profile?.staff?.staffId||profile?.user?.staffId;
     const choices=[];
     if(staff){
       const {data:link}=await db.from("bb_staff_assistant_accounts").select("telegram_user_id").eq("staff_id",staff).eq("active",true).not("verified_at","is",null).maybeSingle();
       if(/^[1-9]\d+$/.test(String(link?.telegram_user_id)))choices.push({key:"personal",label:"My Telegram · Sangha",chat:String(link.telegram_user_id),thread:null});
     }
     // A group is eligible only for a single, authorized location from the saved close.
     let code="";
     if(receipt.cashCounted){
       const {data:lines}=await db.from("daily_cash_close_invoices").select("location_code").eq("close_id",id);
       const codes=[...new Set((lines||[]).map((x:{location_code:string})=>x.location_code))];
       if(codes.length===1)code=String(codes[0]||"");
     }
     if(receipt.arLines?.length){
       const query=db.from("bb_salesman_combined_cash_submissions").select("result");
       const {data:combined}=await (receipt.cashCounted?query.eq("result->sales->>closeId",id):query.eq("request_id",id.slice(3))).maybeSingle();
       const locations=combined?.result?.arCustomerLocationCodes;
       if(!receipt.cashCounted&&locations?.length===1)code=locations[0];
       if(!Array.isArray(locations)||locations.length!==1||locations[0]!==code)code="";
     }
     if(code){
       const {data:allowed}=await user.rpc("bb_has_location_access",{p_location_code:code});
       if(allowed===true){
         // Summary reports share stock topics. Closing receipts need a dedicated route.
         const {data:routes,error:routeError}=await db.from("bb_location_telegram_routes")
           .select("location_code,notification_type,telegram_chat_id,telegram_thread_id,topic_label,active")
           .in("notification_type",["DAILY_CASH_COLLECTION","STOCK_ALLOCATION"]);
         type Route={location_code:string,notification_type:string,telegram_chat_id:string|number,telegram_thread_id:string|number|null,topic_label:string|null,active:boolean};
         const route=routes?.find((r:Route)=>r.notification_type==="DAILY_CASH_COLLECTION"&&r.location_code===code&&r.active);
         const isStock=route&&routes.some((r:Route)=>r.notification_type==="STOCK_ALLOCATION"&&
           String(r.telegram_chat_id)===String(route.telegram_chat_id)&&String(r.telegram_thread_id||0)===String(route.telegram_thread_id||0));
         if(!routeError&&route&&!isStock&&/^-[1-9]\d*$/.test(String(route.telegram_chat_id)))choices.push({key:"location",label:"Daily Sale Cash Collection · "+receipt.location+" ("+code+")"+(route.topic_label?" · "+route.topic_label:""),chat:String(route.telegram_chat_id),thread:route.telegram_thread_id});
       }
     }
     const options=await Promise.all(choices.map(async c=>{
       const bytes=new TextEncoder().encode(JSON.stringify([id,c.key,c.label,c.chat,c.thread]));
       const key=Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",bytes)),v=>v.toString(16).padStart(2,"0")).join("");
       return {key,label:c.label,kind:c.key};
     }));
     if(form.get("action")==="options")return Response.json({success:true,options});
     const target=choices[options.findIndex(c=>c.key===form.get("destination"))];
     if(!target||form.get("action")!=="send")return fail("Destination unavailable or changed. Reopen Share to Telegram.",403);
     const file=form.get("image"),page=Number(form.get("page")),pages=Number(form.get("pages"));
     if(!Number.isInteger(page)||!Number.isInteger(pages)||page<1||pages<page||pages>100)return fail("Invalid page");
     if(!(file instanceof File)||file.type!=="image/png"||file.size>8388608||file.size<32)return fail("Invalid receipt PNG");
     if(new Uint8Array(await file.slice(0,8).arrayBuffer()).join(",")!=="137,80,78,71,13,10,26,10")return fail("Invalid PNG signature");
     const token=Deno.env.get("TELEGRAM_BOT_TOKEN");
     if(!token)return fail("Telegram is not configured.",503);
     const body=new FormData();
     body.append("chat_id",target.chat);
     if(target.thread)body.append("message_thread_id",String(target.thread));
     const dates=(receipt.salesLines||[]).map((line:{date:string})=>line.date);
     // A/R receipt dates are collection dates. Resolve original sale dates for A/R-only receipts.
     if(!dates.length&&receipt.arLines?.length){
       const ids=[...new Set<string>(receipt.arLines.map((line:{invoiceId:string})=>line.invoiceId))];
       for(let i=0;i<ids.length;i+=80){
         const {data,error}=await db.from("invoices").select("invoice_date").in("invoice_id",ids.slice(i,i+80));
         if(error||!data||data.length!==ids.slice(i,i+80).length)return fail("Could not verify selling dates.",409);
         dates.push(...data.map((r:{invoice_date:string})=>r.invoice_date));
       }
     }
     let place=receipt.location;
     if(code&&(!place||place===code)){
       const {data:l}=await db.from("locations").select("location_name").eq("location_code",code).maybeSingle();
       place=l?.location_name||"Unavailable";
     }
     const caption="BIG BROTHER Daily Cash Collection\n📍Location: "+(place||"Unavailable")+
       "\n🗓Sell Date: "+sellDates(dates)+"\n💶Cash Received in KHR: "+khr(receipt.totalKHR)+
       "\n💶Cash Received in USD: "+usd(receipt.totalUSD)+(pages>1?"\nPage "+page+" / "+pages:"");
     body.append("caption",caption);
     body.append("caption_entities",titleEntity(caption));
     body.append("photo",file,"receipt-"+page+".png");
     const response=await fetch("https://api.telegram.org/bot"+token+"/sendPhoto",{method:"POST",body,signal:AbortSignal.timeout(20000)});
     const result=await response.json();
     if(!response.ok||!result?.ok||!result.result?.message_id)return fail(target.key==="personal"?"Telegram rejected the photo. Start Sangha in your private chat and try again.":"Telegram rejected the photo. Check the group topic and bot permissions.",502);
     return Response.json({success:true,sent:true,page});
   }catch{return fail("Could not verify delivery. Check Telegram before retrying.",502)}
 })
};
