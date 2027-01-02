import test from "node:test";
import assert from "node:assert/strict";
import vm from "node:vm";
import {readFileSync} from "node:fs";
import {randomUUID, webcrypto} from "node:crypto";
import {TextEncoder, TextDecoder} from "node:util";
const storage=new Map();
const ctx=vm.createContext({Blob,crypto:{randomUUID,subtle:webcrypto.subtle,getRandomValues:webcrypto.getRandomValues.bind(webcrypto)},URL,URLSearchParams,TextEncoder,TextDecoder,localStorage:{getItem:k=>storage.get(k)??null,setItem:(k,v)=>storage.set(k,v),removeItem:k=>storage.delete(k)},alert:()=>{},console});
const source=readFileSync(new URL("../web/app.js",import.meta.url),"utf8").replace(/\brender\(\);\s*$/,"");
vm.runInContext(readFileSync(new URL("../web/zepto.js",import.meta.url),"utf8"),ctx);
vm.runInContext(source,ctx);
const run=s=>vm.runInContext(s,ctx);
test("UPI handoff accepts recipient IDs and preserves fixed QR payment details",()=>{
 const url=new URL(run('paymentHandoff(parsePaymentQR("shop@bank"), 125.50, "gpay")'));
 assert.equal(url.protocol,"gpay:");
 assert.equal(url.searchParams.get("pa"),"shop@bank");
 assert.equal(url.searchParams.get("am"),"125.50");
 assert.equal(run('paymentHandoff(parsePaymentQR("upi://pay?pa=shop@bank&am=300&sign=abc%2B123"), 300, "upi")'),
   "upi://pay?pa=shop@bank&am=300&sign=abc%2B123");
 assert.equal(run('paymentHandoff(parsePaymentQR("upi://pay?pa=shop@bank&am=300"), 350, "upi")'),null);
 assert.equal(run('parsePaymentQR("https://example.com/?pa=shop@bank")'),null);
 assert.equal(run('parsePaymentQR("upi://pay?pa=a@bank&pa=b@bank")'),null);
});

test("Lite payments require a valid top-up and cannot overspend it",()=>{
 const setup='const top={id:"a",liteTopUp:true,amount:2000,date:"2026-12-15"}; const ride={id:"b",liteFundingID:"a",amount:300,date:"2026-12-20"};';
 assert.doesNotThrow(()=>run('{'+setup+'validateLiteBalances([top,ride]);}'));
 assert.throws(()=>run('{'+setup+'validateLiteBalances([ride]);}'),/without a valid top-up/);
 assert.throws(()=>run('{'+setup+'ride.amount=2001;validateLiteBalances([top,ride]);}'),/enough balance/);
});
test("manual entry replaces receipt parsing and keeps direct item entry",()=>{
 assert.doesNotMatch(source,/parseReceipt|extractPDFText|Tesseract|pdfjsLib|id="parseText"/);
 assert.match(run("entryScreen()"),/data-new="credit"/);
 assert.match(run('expenseEditor({id:"new",items:[]},"import")'),/data-add-item/);
});
test("static zero-amount QR uses the entered amount and signed links stay intact",()=>{
 assert.equal(new URL(run('paymentHandoff(parsePaymentQR("upi://pay?pa=shop@bank&am=0.00"), 55,"gpay")')).searchParams.get("am"),"55.00");
 assert.equal(run('paymentHandoff(parsePaymentQR("upi://pay?pa=shop@bank&sign=abc%2B12"),55,"upi")'),"upi://pay?pa=shop@bank&sign=abc%2B12");
});
test("chronological cross-retailer comparisons including decreases",()=>{
 const rows=run('computePriceInsights([{id:"a",merchant:"Zepto",date:"2026-11-29",items:[{name:"Persimmon 500 g",price:150,quantity:1}]},{id:"b",merchant:"DMart",date:"2026-11-28",items:[{name:"Persimmon 250 g",price:100,quantity:1}]}])');
 assert.equal(rows.length,1);assert.equal(rows[0].prevPrice,400);assert.equal(rows[0].latestPrice,300);assert.equal(rows[0].pct,-25);assert.equal(rows[0].unit,"kg");
});
test("unchanged prices and incompatible units",()=>{
 const rows=run('computePriceInsights([{id:"a",merchant:"Zepto",date:"2026-11-29",items:[{name:"Milk 1L",price:60}]},{id:"b",merchant:"DMart",date:"2026-11-28",items:[{name:"Milk 500 ml",price:30}]},{id:"c",merchant:"DMart",date:"2026-11-27",items:[{name:"Milk 2 pcs",price:99}]}])');
 assert.equal(rows.length,1);assert.equal(rows[0].pct,0);
});
test("empty storage stays empty and category totals reconcile",()=>{
 storage.set("moneylens.transactions","[]");assert.equal(run("loadTransactions().length"),0);
 run('state.transactions=[{amount:100,category:"Groceries",items:[{price:80,category:"Groceries"}]},{amount:55,category:"Food",items:[{price:55,category:"Food"}]}]');
 assert.equal(run("totalsByCategory().reduce((s,i)=>s+i.value,0)"),155);
});
test("raw HTML escaping and date validation",()=>{
 assert.equal(run('esc("<img onerror=alert(1)>")'),"&lt;img onerror=alert(1)&gt;");
 assert.ok(run('validateExpense({merchant:"X",amount:2,date:"2026-02-31",items:[]})'));
});

test("India taxonomy coverage and suggestions",()=>{
 const groups=run("allCategories()");
 assert.ok(groups.length>=30);
 assert.ok(groups.reduce((s,g)=>s+(g.subs||[]).length,0)>=350);
 assert.equal(new Set(groups.map(g=>g.id)).size,groups.length);
 assert.equal(run('suggestedDetail("FASTag recharge").subcategory'),"FASTag & toll");
 assert.equal(run('suggestedDetail("toor dal 1 kg").subcategory'),"Dal & pulses");
 assert.equal(run('suggestedDetail("puja samagri").category'),"Festivals");
});
test("subcategory totals reconcile and aliases preserve unit distinctions",()=>{
 const rows=run('totalsBySubcategory([{amount:110,category:"Groceries",subcategory:"Milk",items:[{price:100,category:"Groceries",subcategory:"Fresh fruits"}]}])');
 assert.equal(rows.reduce((s,x)=>s+x.amount,0),110);
 const history=run('computePriceInsights([{id:"1",merchant:"DMart",date:"2026-11-28",items:[{name:"Amarphal 500 g",productAlias:"Persimmon",price:100}]},{id:"2",merchant:"Zepto",date:"2026-11-29",items:[{name:"Persimmon 250 g",productAlias:"Persimmon",price:60}]},{id:"3",merchant:"DMart",date:"2026-11-29",items:[{name:"Persimmon 2 pcs",productAlias:"Persimmon",price:20}]}])');
 assert.equal(history.length,1);assert.equal(history[0].latestPrice,240);
});

test("merchant key and icon registry are scoped and reject unsafe URLs",()=>{
 assert.equal(run('merchantKey("  DMaRT   Store ")'),"dmart store");
 assert.equal(run('validIcon("data:image/svg+xml;base64,abc=")'),false);
 run('setMerchantIcon("DMart","data:image/jpeg;base64,YWJj")');
 assert.equal(run('merchantIcon(" dmart ")'),"data:image/jpeg;base64,YWJj");
 assert.equal(run('merchantIcon("Zepto")'),"");
 run('setMerchantIcon("DMart",null)');
 assert.equal(run('merchantIcon("DMart")'),"");
});
test("custom subcategories are reusable and duplicate-safe",()=>{
 run('addCustomSubcategory("Groceries","Regional millet")');
 run('addCustomSubcategory("Groceries","regional millet")');
 assert.equal(run('categoryMeta("Groceries").subs.filter(s=>s==="Regional millet").length'),1);
});
test("expense filters include item category, alias, invoice and date",()=>{
 const tx={date:"2026-11-28",merchant:"DMart",category:"Groceries",receipt:{invoiceNumber:"DM-101"},items:[{name:"Amarphal",productAlias:"Persimmon",category:"Food",subcategory:"Fresh fruits"}]};
 const match=f=>run("expenseMatches("+JSON.stringify(tx)+","+JSON.stringify(f)+")");
 assert.equal(match({search:"persimmon dm-101",category:"Food",from:"2026-11-28",to:"2026-11-28"}),true);
 assert.equal(match({category:"Medical"}),false);
 assert.equal(match({from:"2026-11-29"}),false);
});

test("sync revision ancestry blocks resurrection and resolves concurrent edits",()=>{
 const id="11111111-1111-4111-8111-111111111111",a="22222222-2222-4222-8222-222222222222",b="33333333-3333-4333-8333-333333333333",c="44444444-4444-4444-8444-444444444444";
 const tx={id,date:"2026-11-28T06:30:00Z",merchant:"DMart",sourceApp:"Manual",amount:100,currencyCode:"INR",category:"groceries",source:"manual",items:[],confidence:1};
 const ledger=(revision,ancestors,transaction)=>({format:"moneylens-sync-1",records:[{id,revision,ancestors,transaction}]});
 const base=ledger(a,[],tx),deleted=ledger(b,[a],null),edited=ledger(c,[a],{...tx,amount:120});
 const merge=(x,y,p)=>run("mergeSyncLedgers("+JSON.stringify(x)+","+JSON.stringify(y)+","+JSON.stringify(p)+")");
 assert.equal(merge(deleted,base,"reject").ledger.records[0].transaction,null);
 assert.equal(merge(base,deleted,"reject").ledger.records[0].transaction,null);
 assert.equal(merge(deleted,edited,"reject").conflicts.length,1);
 const resolved=merge(deleted,edited,"incoming").ledger;
 assert.equal(resolved.records[0].transaction.amount,120);
 assert.equal(merge(resolved,deleted,"reject").conflicts.length,0);
 assert.equal(merge(resolved,deleted,"reject").ledger.records[0].transaction.amount,120);
});
test("native wire conversion preserves category, date and price",()=>{
 const tx=run('toWire({id:"11111111-1111-4111-8111-111111111111",date:"2026-11-28",merchant:"DMart",amount:100,category:"Groceries",subcategory:"Fresh fruits",source:"manual",items:[{name:"Persimmon 500 g",quantity:2,price:100,category:"Groceries",subcategory:"Fresh fruits",productAlias:"Persimmon"}]})');
 const back=run("fromWire("+JSON.stringify(tx)+")");
 assert.equal(back.date,"2026-11-28");assert.equal(back.items[0].price,100);assert.equal(back.items[0].productAlias,"Persimmon");
});

test("web encryption round trip preserves exact native transaction JSON",async()=>{
 const id="11111111-1111-4111-8111-111111111111",rev="22222222-2222-4222-8222-222222222222";
 const raw='{"id":"'+id+'","date":"2026-11-28T06:30:00Z","merchant":"DMart","sourceApp":"Manual","amount":100,"currencyCode":"INR","category":"groceries","source":"manual","confidence":1,"items":[{"id":"33333333-3333-4333-8333-333333333333","name":"Milk","quantity":3,"unitPrice":33.333333333333333333333333333333333333,"category":"groceries","categoryConfidence":"high"}]}';
 const ledger={format:"moneylens-sync-1",records:[{id,revision:rev,ancestors:[],transactionJSON:raw}]};
 ctx.syncTestLedger=ledger;
 const opened=await run('(async()=>openSync(await sealSync(validateSyncLedger(syncTestLedger),"sync-test-password"),"sync-test-password"))()');
 assert.equal(opened.records[0].transactionJSON,raw);
 await assert.rejects(run('(async()=>openSync(await sealSync(validateSyncLedger(syncTestLedger),"sync-test-password"),"wrong-password"))()'));
});

test("expense screen has collapsible filters, separate totals and accessible tools",()=>{
 const markup=run("orders()");
 assert.match(markup,/<details id="orderFilterDetails"/);
 for(const id of ["orderFrom","orderTo","orderSearch","orderCount","orderTotal","merchantIconsBtn","syncBtn","addCategoryBtn","emptyAddExpense"])assert.equal((markup.match(new RegExp('id="'+id+'"','g'))||[]).length,1,id);
 assert.match(markup,/type="search"/);
});

test("Insights separates funded purchases, credits, pending attempts and bank debits",()=>{
 const result=run(`monthReport([
   {date:"2026-12-01",amount:2000,liteTopUp:true},
   {date:"2026-12-06",amount:300,liteFundingID:"topup"},
   {date:"2026-12-07",amount:25,creditKind:"Refund"},
   {date:"2026-12-08",amount:500,creditKind:"Salary"},
   {date:"2026-12-08",amount:409,upiPending:true},
   {date:"2026-11-08",amount:10}
 ],"2026-12")`);
 assert.equal(result.bank,2000);
 assert.equal(result.spend,300);
 assert.equal(result.refunds,25);
 assert.equal(result.received,525);
 assert.equal(result.net,225);
});
test("CSV escapes formula-like names and distinguishes debits from Lite spending",()=>{
 const csv=run(`transactionsCSV([{merchant:'=2+2',date:'2026-12-03',amount:20,liteFundingID:'top',items:[]}])`);
 assert.ok(csv.includes(`"'=2+2","Lite purchase","20","0","0","20"`));
});
test("full backup protects custom data and rejects damage or an incorrect password", async()=>{
 const before=run("backupSnapshot()");
 const raw=await run('sealBackup(backupSnapshot(),"a long test password")');
 ctx.testBytes=new Uint8Array(await raw.arrayBuffer());
 const result=await run('openBackup(testBytes,"a long test password")');
 assert.deepEqual(result.data,before);
 await assert.rejects(run('openBackup(testBytes,"a different password")'),/Incorrect/);
 ctx.testBytes[ctx.testBytes.length-1]^=1;
 await assert.rejects(run('openBackup(testBytes,"a long test password")'),/damaged/);
 assert.deepEqual(run("backupSnapshot()"),before);
});
test("restore rejects stale or malformed snapshots and rolls back after a failed write",()=>{
 const before=run("backupSnapshot()");
 assert.throws(()=>run('restoreBackup({...backupSnapshot(),transactions:"{}"},backupSnapshot())'),/invalid/);
 assert.throws(()=>run("restoreBackup(backupSnapshot(),{})"),/changed/);
 const write=ctx.localStorage.setItem;
 ctx.localStorage.setItem=(k,v)=>{if(k==="moneylens.web-bills.v1")throw Error("quota");write(k,v);};
 try {
   assert.throws(()=>run(`restoreBackup({...backupSnapshot(),"web-privacy-cover.v1":"on","web-bills.v1":'[{ "id":"a", "name":"wifi", "due":"2026-12-01", "amount":42 }]'},backupSnapshot())`),/storage/);
   assert.deepEqual(run("backupSnapshot()"),before);
 } finally {ctx.localStorage.setItem=write;}
});

vm.runInContext(readFileSync(new URL("../web/bank.js",import.meta.url),"utf8"),ctx);
test("local alert reader omits balances and references, keeps separate payments and skips repeats",async()=>{
 const alert="ICICI Bank Acct XX0000 debited for Rs. 16.75 on 02-Jan-26; Example Cafe credited. UPI: 000111";
 const lite="You carried out 2 transactions worth Rs. 12.00 using your UPI Lite Wallet/s on 02-Jan-26-ICICI Bank";
 const body=["{\\rtf1",alert,alert.replace("000111","000222"),alert,lite,lite,
   "Your payment request was declined.", "Acct XX0000 is credited with Rs. 2.50 on 03-Jan-26 from Example. UPI: 123000",
   "Refund of Rs. 1.00 credited to your ICICI Bank Credit Card XX0000 on 04-Jan-26",
   "ICICI Bank Account XX0000 credited: Rs. 3,200.00 on 06-Jan-26. Info NEFT-test-Example. Available Balance 100000", "}"].join("\\par ");
 const {read,review}=ctx.MoneyLensBank;
 const {rows,repeated}=await read(body);
 assert.equal(repeated,2);
 assert.equal(rows.length,6);
 assert.equal(rows[2].liteSummaryCount,2);
 assert.equal(rows[4].creditKind,"Refund");
 assert.equal(rows[5].amount,3200);
 assert.doesNotMatch(JSON.stringify(rows.map(x=>x.merchant)),/Balance|000111|XX0000/);
 assert.ok(review((await read(body)).rows,rows).every(x=>x.known));
 const existing=[{amount:16.75,date:"2026-01-02",merchant:"Another name"}];
 assert.equal(review(rows,existing).filter(x=>x.possible).length,1);
});
test("Lite totals fill only the part left after itemised payments, including CSV",()=>{
 const rows=[{id:"a",amount:200,liteTopUp:true,date:"2026-01-01"},
   {id:"b",amount:32.25,liteFundingID:"a",date:"2026-01-02"},
   {id:"c",amount:51.20,liteSummaryCount:2,date:"2026-01-02"}];
 const report=run('monthReport('+JSON.stringify(rows)+',"2026-01")');
 assert.equal(report.bank,200);
 assert.equal(report.spend,51.20);
 assert.equal(report.purchases[1].amount,18.95);
 assert.match(run('transactionsCSV('+JSON.stringify(rows)+')'),/"Lite daily total","51.2","0","0","18.95"/);
});
test("merchant suggestions respect exact preferences and leave unknown IDs unassigned",()=>{
 assert.equal(run('merchantDefaults("Example Cafe").category'),"Food");
 assert.equal(run('merchantDefaults("mystery@bank").category'),"Other");
 const key="moneylens.personalization.v1",prior=storage.get(key);
 try{
  storage.set(key,JSON.stringify({icons:[],subs:[],merchants:[{key:"example@bank",name:"Local bakery",category:"Food",subcategory:"Bread"}]}));
  assert.equal(run('merchantDefaults("Payment","EXAMPLE@bank").subcategory'),"Bread");
  assert.equal(run('merchantDefaults("Another","newexample@bank").merchant'),"Another");
 }finally{if(prior)storage.set(key,prior);else storage.delete(key);}
});

test("Bharat QR forwards only the UPI fields and preserves the order reference",async()=>{
 const {exampleQR}=await import("./fixtures/bharat-qr.mjs");
 const payment=ctx.parsePaymentQR(exampleQR("2789"));
 assert.equal(payment.name,"Demo & Co");
 assert.equal(payment.amount,19.8);
 for(const app of ["upi","gpay"]){
   const target=new URL(ctx.paymentHandoff(payment,19.8,app));
   assert.deepEqual(Object.fromEntries(target.searchParams),{
     pa:"test-store@example",pn:"Demo & Co",am:"19.80",mc:"5411",cu:"INR",tr:"order-demo",url:"https://example.org/receipt"
   });
   assert.equal(ctx.paymentHandoff(payment,20,app),null);
 }
 const open=ctx.parsePaymentQR(exampleQR("D34A",{"01":"11","27":null,"54":null}));
 assert.equal(open.amount,null);
 assert.equal(open.address,"test-store@example");
});

test("reject bad CRC, invalid currency, missing merchant reference, duplicate amounts, invalid VPA, fees and card-only codes",async()=>{
 const {exampleQR}=await import("./fixtures/bharat-qr.mjs");
 for(const [crc,overrides] of [
   ["2789",{"54":"29.80"}],["98D4",{"53":"840"}],["50A1",{"27":null}],["54A1",{extra:"540210"}],
   ["67D9",{"26":"0010A0000005240113wrong-address"}],["BEA1",{extra:"550202"}],["F5F3",{"54":"0.00"}],["9AD7",{"26":null}]
 ]) assert.equal(ctx.parsePaymentQR(exampleQR(crc,overrides)),null);
 assert.equal(ctx.qrFields("0002012608trunc"),null);
});

test("pasted UPI alerts deduplicate on reference and support attaching a basket once",async()=>{
 const {read,review}=ctx.MoneyLensBank;
 const sms="ICICI Bank Savings Account XX999 is debited for Rs 59.90 on 18-Feb-26 at 20:10:20 for payment to DEMO STORE from UPI App. UPI Ref. No.: 000003. Call support.";
 const {rows,repeated}=await read([sms,sms,sms.replace("000003","000004")].join(" "));
 assert.equal(rows.length,2);assert.equal(repeated,1);
 assert.equal(rows[0].merchant,"DEMO STORE");
 assert.equal(rows[0].date,"2026-02-18");
 const enriched={...rows[0],items:[{name:"Box",price:59.90}]};
 assert.equal(review([enriched],rows)[0].attach,rows[0]);
 assert.equal(review([enriched],[enriched])[0].known,true);
 assert.equal(review(rows,[enriched])[0].known,true);
 assert.equal(review([enriched],[{...rows[0],amount:100}])[0].attach,undefined);
});
test("unit pricing compares variants in one basket, separates dimensions and counts multipacks",()=>{
 const groups=ctx.priceGroups([{date:"2026-01-01",items:[
  {name:"Salted Makhana 2 × 40 g",quantity:2,price:200},
  {name:"Masala Makhana 20 g",quantity:1,price:30},
  {name:"Makhana 3 pcs",quantity:1,price:60},
  {name:"Soap 2 x 1 ltr",quantity:2,price:160},
  {name:"Loose apples",price:80}
 ]}]);
 assert.equal(groups.length,3);assert.equal(groups[0].length,2);
 assert.equal(groups[0][0].rate,1.25);assert.equal(groups[0][1].rate,1.5);
 assert.equal(groups.find(g=>g[0].base==="ml")[0].rate,.04);
});
test("equal, percentage and sale shares reconcile to paise without adding another expense",()=>{
 const tx={amount:100.01,items:[{},{},{}]};
 const people=[{percent:65},{percent:35}];
 const plan={people,mode:"items",lines:[{price:70,owner:0},{price:70,owner:1},{price:30.01,owner:0,full:true}]};
 assert.deepEqual([...ctx.splitShares(tx,plan)],[6501,3500]);
 assert.deepEqual([...ctx.splitShares(tx,{mode:"equal",people})],[5001,5000]);
 assert.deepEqual([...ctx.splitShares(tx,{mode:"percent",people})],[6501,3500]);
 assert.equal(ctx.splitBalance({...tx,split:plan}).due,35);
 people[1].settled=true;
 assert.equal(ctx.splitBalance({...tx,split:plan}).due,0);
 assert.throws(()=>ctx.splitShares(tx,{mode:"percent",people:[{percent:35},{percent:75}]}),/100%/);
 plan.lines[2].price=103;
 assert.throws(()=>ctx.splitShares(tx,plan),/exceed/);
});
test("unmatched amount stays separate from item categories",()=>{
 const tx={category:"Food",amount:90,items:[{price:40,category:"Food"}],receipt:{subtotal:40,fees:5}};
 const parts=ctx.purchaseAllocations(tx);
 assert.equal(parts.reduce((s,t)=>s+t.cents,0),9000);
 assert.equal(parts.find(p=>p.category==="Other").cents,4500);
});

const zepto = ctx.MoneyLensZepto;
const part = {date:"2026-02-04", order:"SAMPLE999A", group:"2026-02-04|SAMPLE999", number:"DEMO01",
  subtotal:9500, fees:500, total:10000, items:[{name:"Test rice 500 g",quantity:2,price:95}]};
const debit = {id:"tx", merchant:"Zepto", date:part.date, amount:100, items:[]};
const hint = () => ({category:"Groceries"});

test("Zepto invoices wait without creating payments, group by order and append later parts exactly once",()=>{
  const waiting=zepto.plan([], [part,part]);
  assert.equal(waiting.duplicates,1);
  const result=zepto.apply([],waiting.groups,[],hint);
  assert.equal(result.transactions.length,0);
  assert.equal(result.pending.length,1);
  const first=zepto.plan([debit], result.pending);
  assert.equal(first.groups[0].target,debit.id);
  const {transactions}=zepto.apply([debit],first.groups,[debit.id],hint);
  const extra={...part,number:"DEMO02",order:"SAMPLE999B"};
  const next=zepto.plan(transactions,[part,extra]);
  assert.equal(next.duplicates,1);
  assert.equal(next.groups[0].total,20000);
  assert.equal(next.groups[0].target,undefined);
  const saved=zepto.apply(transactions,next.groups,[debit.id],hint).transactions;
  assert.equal(saved.length,1);
  assert.equal(saved[0].amount,100);
  assert.equal(saved[0].items.length,2);
  assert.equal(saved[0].receipt.fees,10);
  assert.equal(saved[0].receipt.warnings.length,1);
  assert.equal(zepto.plan(saved,[part,extra]).groups.length,0);
  const together=zepto.plan([{...debit,amount:200}],[extra,part]);
  assert.equal(together.groups.length,1);
  assert.equal(together.groups[0].target,debit.id);
});

test("Zepto matching requires uniqueness and leaves protected purchases alone",()=>{
  const group=patch=>zepto.plan([{...debit,...patch}],[part]).groups[0];
  for(const patch of [{merchant:"Another shop"},{split:{}},{items:part.items},{upiPending:true},{creditKind:"refund"},{liteTopUp:true}]){
    assert.equal(group(patch).candidates.length,0);
  }
  assert.equal(group({amount:101.01}).target,undefined);
  assert.equal(group({amount:99.99}).target,debit.id);
  assert.equal(group({date:"2026-02-03"}).target,undefined);
  assert.equal(zepto.plan([debit,{...debit,id:"two"}],[part]).groups[0].target,undefined);
  const {groups}=zepto.plan([debit],[part,{...part,group:part.date+"|SAMPLE1",order:"SAMPLE1",number:"DEMO03"}]);
  assert.ok(groups.every(g=>!g.target));
  assert.throws(()=>zepto.apply([debit],groups,[debit.id,debit.id],hint),/different payment/);
  const legacy={...debit,items:part.items,receipt:{adapter:"Zepto",subtotal:95,fees:5}};
  assert.equal(zepto.plan([legacy],[part]).duplicates,1);
  assert.throws(()=>zepto.plan([],[{...part,total:999}]),/Incomplete/);
});

test("mandate, bill receipt and card spend stay distinct from income and repeated notifications",async()=>{
  const mandate="Rs 321.45 debited from ICICI Bank Savings Account XX000 on 02-Feb-26 towards CRED CCBP for UPI Mandate MerchantMandate with Ref No. 00001001.";
  const ack="Payment of Rs 321.45 has been received on your ICICI Bank Credit Card XX0000 through Bharat Bill Payment System on 02-FEB-26.";
  const second="ICICI Bank Savings Account XX000 is debited for Rs 321.45 on 04-Feb-26 at 14:00:00 for payment to Demo merchant from UPI App. UPI Ref. No.: 00001002.";
  const card="INR 1,000.90 spent using ICICI Bank Card XX0000 on 06-Feb-26 on DEMO STORE. Avl Limit: INR 2,91,134.23.";
  const other=mandate.replace("CRED CCBP","Demo subscription").replace("MerchantMandate","UPI Mandate").replace("00001001","00001003");
  const {rows,repeated,acknowledgements}=await ctx.MoneyLensBank.read([mandate,ack,second,card,other,card].join(" "));
  assert.equal(repeated,1);
  assert.equal(acknowledgements,1);
  assert.equal(rows.length,4);
  assert.equal(rows.filter(t=>t.creditKind).length,0);
  assert.equal(rows.filter(t=>t.cardRepayment).length,1);
  assert.equal(rows[0].cardRepayment,true);
  const report=ctx.monthReport(rows,"2026-02");
  assert.equal(report.bank,1965.25);
  assert.equal(report.spend,1643.8);
  assert.doesNotMatch(JSON.stringify(rows),/Avl Limit|00001002|XX000|291134/);
  assert.equal((await ctx.MoneyLensBank.read(ack)).rows.length,0);
  assert.equal((await ctx.MoneyLensBank.read(mandate+" "+ack.replace("02-FEB","03-FEB"))).rows[0].cardRepayment,undefined);
  assert.ok(ctx.MoneyLensBank.review(rows,rows).every(r=>r.known));
});

test("bank matches allow modest reductions only for unique orders and protect reserved debits",()=>{
  const t={...debit,amount:98.05,bankFingerprint:"a".repeat(64)};
  const choose=(payment,parts=[part])=>zepto.plan([payment],parts).groups[0].target;
  assert.equal(choose(t),t.id);
  assert.equal(choose({...t,amount:97}),undefined);
  assert.equal(choose({...t,amount:102}),undefined);
  assert.equal(choose({...t,bankFingerprint:null}),undefined);
  assert.equal(choose(t,[{...part,order:"SAMPLE999B"}]),undefined);
  assert.equal(choose({...t,merchant:"NotZepto"}),undefined);
  const other={...part,number:"DEMO04",order:"DEMO444A",group:part.date+"|DEMO444",total:11000,subtotal:10500,items:[{name:"Beans",price:105,quantity:1}]};
  const plan=zepto.plan([t,{...t,id:"two",amount:170}],[part,other]);
  assert.equal(plan.groups[1].candidates.length,1);
  assert.equal(plan.groups[1].suggestion.tx.id,"two");
  assert.equal(plan.groups[1].target,undefined);
  const result=zepto.apply([t],[plan.groups[0]],[t.id],hint);
  assert.equal(result.transactions[0].amount,98.05);
  assert.equal(result.transactions[0].receipt.warnings.length,1);
});

test("generated backup keys are distinct and restore a waiting invoice without storing the key",async()=>{
 const key=ctx.generateBackupPassphrase();
 assert.match(key,/^(?:[A-HJ-NP-Z2-9]{4}-){7}[A-HJ-NP-Z2-9]{4}$/);
 assert.notEqual(key,ctx.generateBackupPassphrase());
 const data=ctx.backupSnapshot();
 data.transactions=JSON.stringify({format:"moneylens-local-1",transactions:[],records:[],pendingZepto:[part]});
 const bytes=new Uint8Array(await (await ctx.sealBackup(data,key)).arrayBuffer());
 assert.equal(Buffer.from(bytes).includes(key),false);
 assert.equal((await ctx.openBackup(bytes,key)).data.transactions,data.transactions);
 assert.ok(!JSON.stringify([...storage]).includes(key));
});

test("one-time handoffs keep merchant encoding and guard repeat attempts",()=>{
 const uri="upi://pay?pa=ticket@bank&pn=Metro%20Station&am=18.00&tr=ticket001&url=https%3A%2F%2Fexample.org%2Fa%2Bb";
 const payment=ctx.parsePaymentQR(uri);
 assert.equal(ctx.paymentHandoff(payment,18,"gpay"),uri.replace("upi://pay","gpay://upi/pay"));
 const tx={amount:18,merchantRef:"ticket@bank",merchant:"Metro Station",upiPending:true,upiStartedAt:1000};
 assert.equal(ctx.paymentConflict([tx],payment,18,1200).reason,"pending");
 const rotated=ctx.parsePaymentQR("upi://pay?pa=gate2@bank&pn=Metro%20Station&am=18");
 assert.equal(ctx.paymentConflict([tx],rotated,18,1400).reason,"pending");
 assert.equal(ctx.paymentConflict([{...tx,upiRequest:uri}],payment,18,500000).reason,"reference");
 const paid={...tx,upiPending:false};
 assert.equal(ctx.paymentConflict([paid],payment,18,2000).reason,"recent");
 assert.equal(ctx.paymentConflict([paid],payment,18,500000),null);
 assert.equal(ctx.paymentConflict([{...paid,upiReference:"ticket001"}],payment,18,500000).reason,"reference");
 assert.equal(ctx.paymentConflict([tx],payment,25,2000),null);
});

test("itemised transfer completes a partial receipt only for verified matching lines",()=>{
 const existing={...debit,bankFingerprint:"a".repeat(64),items:part.items,receipt:{adapter:"Zepto",invoiceNumber:"ONE"}};
 const incoming={...existing,id:"other",items:[...part.items,{name:"Flour",quantity:1,price:5}],receipt:{adapter:"Zepto",invoiceNumber:"ONE, TWO"}};
 const check=(t)=>ctx.MoneyLensBank.review([incoming],[t])[0];
 assert.equal(check(existing).attach,existing);
 assert.ok(check({...existing,split:{}}).known);
 assert.ok(check({...existing,items:[{...part.items[0],name:"edited"}]}).known);
 assert.ok(check({...existing,items:incoming.items}).known);
});

vm.runInContext(readFileSync(new URL("../web/amazon.js",import.meta.url),"utf8"),ctx);
const amz=ctx.MoneyLensAmazon;
const demoOrder=(code,total)=>({id:"400-0000000-000000"+code,date:"2026-03-03",total,fees:0,items:[{name:"Demo",quantity:1,cost:total}]});
const charge={id:"card",merchant:"AMAZON PAY IN G",date:"2026-03-03",amount:135,items:[]};
test("repeat copies only purchase details to a fresh manual record with editable local time",()=>{
 const original={...charge,merchant:"Metro",category:"Transport",subcategory:"Train",source:"upiDeepLink",time:"18:20",
   items:[{id:"line",name:"Ticket",quantity:1,price:135,category:"Transport"}],upiReference:"old",upiRequest:"upi://pay",
   bankFingerprint:"previous",receipt:{},split:{},liteFundingID:"old"};
 const copy=ctx.repeatExpense(original,new Date(2026,2,4,8,5));
 assert.equal(copy.date,"2026-03-04");assert.equal(copy.time,"08:05");
 assert.equal(copy.amount,original.amount);assert.equal(copy.category,original.category);
 assert.notEqual(copy.id,original.id);assert.notEqual(copy.items[0].id,original.items[0].id);
 for(const key of ["upiRequest","upiReference","bankFingerprint","receipt","split","liteFundingID"])assert.ok(!(key in copy));
 assert.equal(copy.source,"manual");assert.equal(original.time,"18:20");
 const wire=ctx.toWire(copy);
 assert.equal(ctx.fromWire(wire).time,"08:05");
 assert.throws(()=>ctx.repeatExpense({...original,upiPending:true}));
});
test("combined Amazon orders attach to a single debit exactly once, including invoice-first imports",()=>{
 const a=demoOrder(1,3500),b=demoOrder(2,2000),c=demoOrder(3,8000);
 const waiting=amz.plan([],[a,b,c,a]);
 assert.equal(waiting.duplicates,1);
 const held=amz.apply([],waiting.orders,[],hint);
 assert.equal(held.pending.length,3);assert.equal(held.transactions.length,0);
 const {orders}=amz.plan([charge],held.pending);
 assert.ok(orders.every(o=>o.target===charge.id));
 const linked=amz.apply([charge],orders,orders.map(o=>o.target),hint);
 assert.equal(linked.matched,1);assert.equal(linked.transactions.length,1);
 assert.equal(linked.transactions[0].items.length,3);assert.equal(linked.transactions[0].amount,135);
 assert.equal(amz.plan(linked.transactions,[a,b,c]).duplicates,3);
 assert.equal(amz.plan([{...linked.transactions[0],receipt:{adapter:"Amazon"}}],[a,b,c]).duplicates,3);
 assert.throws(()=>amz.apply([charge],orders,[charge.id],hint),/equal/);
});
test("ambiguous combinations, refunds, split bills and unrelated charges cannot auto-match",()=>{
 const parts=[demoOrder(1,3500),demoOrder(2,10000)];
 for(const patch of [{amount:135.01},{creditKind:"Refund"},{merchant:"Amazon Pay Cred"},{split:{}},{items:[{}]},{upiPending:true},{merchant:"Grocery store"}]){
   assert.ok(amz.plan([{...charge,...patch}],parts).orders.every(o=>!o.target));
 }
 assert.ok(amz.plan([charge,{...charge,id:"different"}],parts).orders.every(o=>!o.target));
 assert.ok(amz.plan([charge],[...parts,demoOrder(3,13500)]).orders.every(o=>!o.target));
});
test("printed order summary reconciles item quantities, fees and discount in paise",()=>{
 const body="Order Summary\nOrder placed 3 March 2026 Order number 400-0000000-0000001\nItem(s) Subtotal: ₹150.00\nShipping: ₹0.00\nMarketplace Fee: ₹2.00\nTotal: ₹152.00\nPromotion Applied: -₹15.00\nGrand Total: ₹137.00\n2 x Demo pack\nSold by: Example\n₹75.00";
 const p=amz.textSummary(body);
 assert.equal(p.items[0].quantity,2);assert.equal(p.items[0].cost,13500);assert.equal(p.fees,200);
 assert.throws(()=>amz.textSummary(body.replace("137.00","137.50")));
});
test("single-page Amazon tax invoices require all rows to agree with the total",()=>{
 const line=(y,values)=>values.map(([x,s])=>({x,y,s}));
 const cells=[...line(100,[[15,"Sl."],[110,"Description"],[246,"Unit Price"],[285,"Qty"],[514,"Total Amount"]]),
 ...line(140,[[15,"1"],[110,"Demo rice"],[246,"₹50.00"],[285,"2"],[514,"₹100.00"]]),...line(196,[[28,"TOTAL:"],[514,"₹100.00"]])];
 const text="Amazon Tax Invoice Order Number: 400-0000000-0000001 Order Date: 03.03.2026";
 assert.equal(amz.taxInvoice(text,cells).items[0].quantity,2);
 cells.at(-1).s="₹200.00";
 assert.throws(()=>amz.taxInvoice(text,cells));
});

test("payment links reject ambiguous fields and unsafe invoice destinations",()=>{
 const base="upi://pay?pa=shop@bank&am=10&";
 for(const extra of ["url=javascript%3Aalert(1)","url=http://example.org","url=https://a@b.example",
    "url=https://a.example&url=https://b.example","am%00=1","pn=%E2%80%AEshop","pa=second@bank"]){
   assert.equal(ctx.parsePaymentQR(base+extra),null);
 }
 assert.ok(ctx.parsePaymentQR(base+"url=https%3A%2F%2Fexample.org%2Finvoice"));
});
test("a malformed waiting order cannot be restored from a backup",()=>{
 const part=demoOrder(1,1200);
 for(const patch of [{date:"2026-02-31"},{discount:-2},{items:[{name:"Demo",quantity:10001,cost:1200}]}]){
   const transactions=JSON.stringify({format:"moneylens-local-1",transactions:[],records:[],pendingAmazon:[{...part,...patch}]});
   assert.throws(()=>ctx.validateBackup({...ctx.backupSnapshot(),transactions}),/invalid/);
 }
});
