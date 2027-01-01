import assert from "node:assert/strict";
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { resolve, extname } from "node:path";
import { webkit } from "playwright";
import { prepareZXingModule, writeBarcode } from "zxing-wasm/writer";
import { exampleQR } from "./fixtures/bharat-qr.mjs";
const root=resolve("dist");
const types={".html":"text/html",".js":"text/javascript",".css":"text/css",".json":"application/json",".webmanifest":"application/manifest+json",".png":"image/png"};
const server=createServer(async(req,res)=>{
 try{
  const pathname=new URL(req.url,"http://localhost").pathname;
  const file=resolve(root,"."+ (pathname==="/"?"/index.html":pathname));
  if(!file.startsWith(root+"/"))throw Error("invalid path");
  const data=await readFile(file);
  res.writeHead(200,{"Content-Type":types[extname(file)]||"application/octet-stream"});res.end(data);
 }catch{res.writeHead(404);res.end();}
});
await new Promise(r=>server.listen(0,"127.0.0.1",r));
let browser;
try{
 browser=await webkit.launch({headless:true});
 for(const width of [320,375,393,430,1024,1440]){
  const context=await browser.newContext({viewport:{width,height:820},isMobile:width<700,hasTouch:width<700,deviceScaleFactor:2,serviceWorkers:"block"});
  const page=await context.newPage();
  await page.route("https://www.tradingview-widget.com/**", route => route.fulfill({body:"Market chart test fixture"}));
  if(width===393){
    // Capture external navigation, while exercising the actual decoder and payment logic.
    await page.route("**/app.js?*",async route=>{
      const source=await readFile(resolve(root,"app.js"),"utf8");
      await route.fulfill({contentType:"text/javascript",body:source.replace("window.location.assign(launch.href)","window.testHandoffs.push(launch.href)")});
    });
    await page.addInitScript(()=>{
      window.testHandoffs=[];
      document.addEventListener("click",e=>{
        if(e.target.closest("[data-handoff]")){e.preventDefault();window.testHandoffs.push(e.target.href);}
      },true);
    });
  }
  await page.goto("http://127.0.0.1:"+server.address().port);
  await page.getByRole("button",{name:"Market School",exact:true}).click();
  await page.locator("[data-library]").click();
  assert.equal(await page.locator("[data-list] details").count(),18);
  assert.equal(await page.locator("[data-open]").count(),892);
  await page.getByLabel("Search lessons").fill("12.603");
  await page.locator('[data-open="m12c603"]').click();
  await page.locator("[data-branch='2']").click();
  assert.equal(await page.locator("[data-dial]").inputValue(),"2");
  await page.locator("[data-library]").click();
  await page.getByLabel("Module",{exact:true}).selectOption("labs");
  await page.getByLabel("Search lessons").fill("candle");
  await page.locator('[data-open="candle"]').click();
  await page.locator("[data-dial]").press("End");
  assert.match(await page.locator("[data-observation]").textContent(),/16 trades/);
  await page.locator("[data-reset]").click();
  await page.locator("[data-step='3']").click();
  await page.locator(".school-choices [data-answer='0']").click();
  assert.ok(await page.locator("[data-next]").isDisabled());
  await page.locator(".school-choices [data-answer='1']").click();
  await page.locator("[data-next]").click();
  await page.reload();
  await page.locator(".studio").waitFor();
  assert.match(await page.locator("[data-count]").innerText(),/1 of 34/);
  assert.equal(await page.locator(".studio h2").textContent(),"Can an index hide a sell-off?");
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px lesson overflow");
  await page.getByRole("button",{name:"Home",exact:true}).click();
  await page.locator('[data-tab="orders"]').click();
  assert.equal(await page.locator("#orderFilterDetails").getAttribute("open"),null);
  await page.locator("#orderFilterDetails summary").click();
  const overflow=await page.evaluate(()=>{
   const root=document.querySelector("#orders .order-filters").getBoundingClientRect();
   return [...document.querySelectorAll("#orders .order-filters input,#orders .order-filters select")].map(el=>({id:el.id,left:el.getBoundingClientRect().left,right:el.getBoundingClientRect().right})).filter(r=>r.left<root.left-1||r.right>root.right+1);
  });
  assert.deepEqual(overflow,[],width+"px filter overflow");
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px document overflow");
  await page.locator("#orderFrom").fill("2026-11-01");
  await page.locator("#orderTo").fill("2026-11-30");
  assert.equal(await page.locator("#orderFilterCount").textContent(),"2");
  await page.locator("#clearOrderFilters").click();
  assert.equal(await page.locator("#orderFrom").inputValue(),"");
  await page.locator(".expense-tools summary").click();
  assert.ok(await page.locator("#syncBtn").isVisible());
  await page.locator(".expense-tools summary").click();
  await page.locator("#manualOrder").click();
  await page.locator("[data-merchant]").fill("Long merchant name for a compact display");
  await page.locator("[data-date]").fill("2026-11-28");
  await page.locator("[data-amount]").fill("123.45");
  await page.reload();
  assert.equal(await page.locator("#import.active [data-merchant]").inputValue(),"Long merchant name for a compact display");
  assert.equal(await page.locator("#import.active [data-amount]").inputValue(),"123.45");
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px editor overflow");
  await page.locator("[data-expense-mode=import] button.primary[type=submit]").click();
  await page.waitForSelector("#orders.active");
  assert.equal(await page.locator("#orderCount").textContent(),"1 transaction");
  await page.locator("#orderSearch").fill("not present");
  assert.equal(await page.locator("#orderCount").textContent(),"0 transactions");
  assert.equal(await page.locator("#emptyTitle").textContent(),"No matching transactions");
  await page.locator("#manualCredit").click();
  await page.locator("[data-credit]").selectOption("Refund");
  await page.locator("[data-merchant]").fill("Refund source");
  await page.locator("[data-amount]").fill("25");
  await page.getByRole("button",{name:"Save credit"}).click();
  assert.equal(await page.locator("#orderTotal").textContent(),"₹123.45");
  assert.equal(await page.locator("#creditTotal").textContent(),"₹25");
  await page.locator(".expense-tools summary").click();
  await page.locator("#manualLite").click();
  await page.locator("#import.active [data-amount]").fill("2000");
  await page.getByRole("button",{name:"Save top-up"}).click();
  await page.locator("#manualOrder").click();
  await page.locator("#import.active [data-merchant]").fill("Cab ride");
  await page.locator("#import.active [data-amount]").fill("300");
  await page.locator("#import.active [data-lite-funding]").selectOption({index:1});
  await page.getByRole("button",{name:"Save expense"}).click();
  assert.equal(await page.locator("#orderTotal").textContent(),"₹2,123.45");
  assert.ok(await page.locator("#orders.active").getByText("Paid from UPI Lite",{exact:true}).isVisible());
  await page.locator('[data-tab="dashboard"]').click();
  await page.locator("#dashboard [data-scan-pay]").click();
  await page.locator("[data-pay-input]").fill("upi://pay?pa=shop@bank&pn=Shop&am=150");
  assert.equal(await page.locator("[data-pay-amount]").inputValue(),"150");
  assert.equal(await page.locator("[data-payee]").textContent(),"Shop · shop@bank");
  await page.locator("[data-pay-close]").click();
  if(width===393){
    // Feed the static QR through a canvas stream. No hardware camera or payment app is used.
    const svg=await readFile(resolve("tests/fixtures/upi-test-qr.svg"),"utf8");
    await page.evaluate(async src=>{
      const image=new Image();
      image.src="data:image/svg+xml;charset=utf-8,"+encodeURIComponent(src);
      await image.decode();
      const canvas=document.createElement("canvas");
      canvas.width=image.width;canvas.height=image.height;
      const stream=canvas.captureStream(12);
      window.testTrack=stream.getVideoTracks()[0];
      const timer=setInterval(()=>{
        if(window.testTrack.readyState==="ended")clearInterval(timer);
        else canvas.getContext("2d").drawImage(image,0,0);
      },80);
      window.testDevices=navigator.mediaDevices;
      Object.defineProperty(window.testDevices,"getUserMedia",{value:async()=>stream});
    },svg);
    await page.locator("#dashboard [data-scan-pay]").click();
    await page.locator("[data-camera]").click();
    await page.locator("[data-finish]").waitFor({timeout:6000});
    assert.equal(await page.evaluate(()=>window.testTrack.readyState),"ended");
    assert.equal(await page.evaluate(()=>window.testHandoffs.length),1);
    await page.locator("[data-finish]").click();
    page.once("dialog",dialog=>dialog.accept());
    await page.locator("[data-pay-discard]").click();
    await page.locator('[data-tab="dashboard"]').click();
    await page.evaluate(()=>window.testHandoffs=[]);
  }
  if(width===393){
    await page.locator("#dashboard [data-scan-pay]").click();
    await page.locator("[data-qr-file]").setInputFiles(resolve("tests/fixtures/upi-test-qr.svg"));
    await page.locator("[data-finish]").waitFor({timeout:5000});
    const first=await page.evaluate(()=>window.testHandoffs);
    assert.equal(first.length,1);
    const intent=new URL(first[0]);
    assert.equal(intent.protocol,"gpay:");
    assert.equal(intent.searchParams.get("pa"),"example@bank");
    assert.equal(intent.searchParams.get("am"),"128.50");
    assert.ok(await page.locator("[data-capture]").isHidden());
    await page.locator("[data-handoff]").click();
    assert.deepEqual(await page.evaluate(()=>window.testHandoffs),[first[0],first[0]]);
    await page.locator("[data-finish]").click();
    await page.locator("#orders.active").waitFor();
    assert.equal(await page.locator("[data-pay-retry]").count(),1);
    assert.equal(await page.locator("#orderTotal").textContent(),"₹2,123.45");
    await page.reload();
    await page.locator('[data-tab="orders"]').click();
    await page.locator("[data-pay-retry]").click();
    assert.equal(await page.locator("[data-handoff]").getAttribute("href"),first[0]);
    await page.locator("[data-switch-pay]").click();
    assert.match(await page.locator("[data-handoff]").getAttribute("href"),/^upi:\/\/pay/);
    await page.locator("[data-finish]").click();
    page.once("dialog",dialog=>dialog.accept());
    await page.locator("[data-pay-discard]").click();
    await page.locator('[data-tab="dashboard"]').click();
  }
  if(width===393){
    // Generate a fictional merchant QR locally. Force the preview pass to
    // miss so this exercises the bundled WebAssembly reader and real handoff.
    const wasmBinary=await readFile(resolve("node_modules/zxing-wasm/dist/writer/zxing_writer.wasm"));
    prepareZXingModule({overrides:{wasmBinary}});
    const {image}=await writeBarcode(exampleQR("2789"),{format:"QRCode",scale:5});
    await page.evaluate(()=>{window.testHandoffs=[];window.jsQR=()=>null;});
    await page.click("#dashboard [data-scan-pay]");
    await page.locator("[data-qr-camera]").setInputFiles({
      name:"example.png",mimeType:"image/png",buffer:Buffer.from(await image.arrayBuffer())
    });
    await page.locator("[data-finish]").waitFor({timeout:6000});
    const launches=await page.evaluate(()=>window.testHandoffs);
    assert.equal(launches.length,1);
    const intent=new URL(launches[0]);
    assert.equal(intent.searchParams.get("tr"),"order-demo");
    assert.equal(intent.searchParams.get("am"),"19.80");
    assert.equal(intent.searchParams.get("pa"),"test-store@example");
    assert.ok(await page.locator("[data-pay-amount]").evaluate(el=>el.readOnly));
    assert.ok(!await page.evaluate(()=>JSON.stringify(localStorage).includes("000201010212")));
    await page.click("[data-finish]");
    page.once("dialog",dialog=>dialog.accept());
    await page.locator("[data-pay-discard]").click();
    await page.locator('[data-tab="dashboard"]').click();
  }
  await page.getByRole("button",{name:"Household plan"}).click();
  await page.locator('[data-path="people.0.income"]').fill("80000");
  await page.locator('[data-path="people.1.income"]').fill("200000");
  await page.locator('[data-path="costs.0.amount"]').fill("100000");
  assert.match(await page.locator("[data-shares]").textContent(),/28,571.43/);
  await page.locator('[data-path="custom"]').selectOption("equal");
  assert.match(await page.locator("[data-shares]").textContent(),/50,000/);
  await page.locator('[data-path="custom"]').selectOption("custom");
  await page.locator('[data-path="percent"]').fill("15");
  assert.match(await page.locator("[data-shares]").textContent(),/15,000/);
  await page.locator('[data-remove="costs"]').first().click();
  await page.locator("[data-undo]").click();
  assert.equal(await page.locator('[data-budget]').textContent(),"₹1,00,000");
  assert.ok(await page.evaluate(()=>[...document.querySelectorAll(".plan-row")].every(row=>row.scrollWidth<=row.clientWidth+1)),width+"px plan overflow");
  await page.getByRole("button",{name:"Save household plan"}).click();
  await page.reload();
  await page.getByRole("button",{name:"Household plan"}).click();
  assert.equal(await page.locator('[data-path="costs.0.amount"]').inputValue(),"100000");
  await page.getByRole("navigation").getByRole("button",{name:"More",exact:true}).click();
  await page.getByRole("button",{name:"Backup & restore"}).click();
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px backup overflow");
  if(width===393){
    await page.click("[data-generate]");
    const generated=await page.locator("[data-password]").inputValue();
    assert.equal(generated.length,39);
    assert.ok(await page.locator("[data-backup]").isDisabled());
    await page.check("[data-kept]");
    const download=page.waitForEvent("download",{timeout:12000});
    await page.locator("[data-backup]").click();
    await page.locator("[data-files] a").waitFor({timeout:5000});
    if(await page.locator("[data-files] button").count())await page.locator("[data-files] a").click();
    const file=await download;
    assert.match(file.suggestedFilename(),/\.mlbackup$/);
    const bytes=await readFile(await file.path());
    assert.equal(bytes.includes("Cab ride"),false);
    const before=await page.evaluate(()=>({...localStorage}));
    assert.ok(!JSON.stringify(before).includes(generated));
    assert.ok(!bytes.includes(generated));
    await page.evaluate(()=>{localStorage.removeItem("moneylens.transactions");localStorage.removeItem("moneylens.household.v1");});
    await page.reload();
    await page.locator('[data-tab="orders"]').click();
    await page.locator('#orders [data-tab="sources"]').click();
    await page.locator("[data-unlock]").fill(generated);
    await page.locator("[data-file]").setInputFiles({name:file.suggestedFilename(),mimeType:"application/octet-stream",buffer:bytes});
    await page.locator("[data-preview]").click();
    await page.locator("[data-restore]").waitFor({timeout:5000});
    page.once("dialog",dialog=>dialog.accept());
    await Promise.all([page.waitForEvent("load"),page.locator("[data-restore]").click()]);
    assert.deepEqual(await page.evaluate(()=>({...localStorage})),before);
  }
  await page.locator('[data-tab="insights"]').click();
  assert.equal(await page.locator(".flow-chart button").count(),6);
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px Insights overflow");
  await page.locator(".flow-chart button").first().click();
  assert.equal(await page.locator(".flow-chart button").first().getAttribute("aria-pressed"),"true");
  await page.getByRole("navigation").getByRole("button",{name:"More",exact:true}).click();
  await page.getByRole("button",{name:"Market Pulse"}).click();
  const quotes = new URL(await page.locator(".market-feed").getAttribute("src"));
  assert.equal(quotes.origin, "https://www.tradingview-widget.com");
  assert.equal(JSON.parse(decodeURIComponent(quotes.hash.slice(1))).symbol, "BSE:SENSEX");
  await page.getByLabel("Interval", {exact:true}).selectOption("W");
  const weekly = new URL(await page.locator(".market-feed").getAttribute("src"));
  assert.equal(JSON.parse(decodeURIComponent(weekly.hash.slice(1))).interval, "W");
  await page.getByLabel("Chart type").selectOption("quick");
  const overview = new URL(await page.locator(".market-feed").getAttribute("src"));
  assert.match(overview.pathname, /market-overview/);
  await page.getByLabel("Instrument", {exact:true}).selectOption("NSE:NIFTY");
  assert.equal(await page.locator(".market-feed").count(),0);
  assert.match(await page.getByRole("link",{name:"Open full chart"}).getAttribute("href"),/symbol=NSE%3ANIFTY/);
  assert.ok(await page.getByRole("link",{name:"Open NSE market data"}).isVisible());
  await page.getByRole("button",{name:"Learn the basics"}).click();
  await page.getByRole("button",{name:"Session 3",exact:true}).click();
  assert.match(await page.locator("[data-candle-result]").textContent(),/Closed ₹5 lower/);
  await page.locator('[name="oil"]').fill("10");
  await page.locator('[name="fx"]').fill("10");
  assert.match(await page.locator("[data-scenario]").textContent(),/21\.00%/);
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px market overflow");
  await page.getByRole("button",{name:"Nifty 50 NSE:NIFTY"}).click();
  await page.locator("[data-market-save]").click();
  assert.equal(await page.getByRole("button",{name:"Nifty 50 NSE:NIFTY"}).count(),0);
  await page.locator(".tool-back").click();
  await page.getByRole("button",{name:"Market Pulse"}).click();
  assert.equal(await page.getByRole("button",{name:"Nifty 50 NSE:NIFTY"}).count(),0);
  if (width===393) {
   await context.setOffline(true);
   await page.getByRole("button",{name:"Reload chart"}).click();
   assert.match(await page.locator("[data-feed]").textContent(),/offline/);
   await context.setOffline(false);
   await page.getByRole("button",{name:"Reload chart"}).click();
   assert.equal(await page.locator(".market-feed").count(),1);
  }
  await page.locator(".tool-back").click();
  await page.getByRole("button",{name:"Spending coach"}).click();
  await page.getByRole("button",{name:"This month",exact:true}).click();
  assert.match(await page.locator("[data-answer]").textContent(),/₹300/);
  await page.locator(".tool-back").click();
  await page.getByRole("button",{name:"Portfolio",exact:true}).click();
  await page.locator('#toolContent [name="name"]').fill("Test fund");
  await page.locator('#toolContent [name="units"]').fill("10");
  await page.locator('#toolContent [name="cost"]').fill("100");
  await page.locator('#toolContent [name="price"]').fill("120");
  await page.locator('#toolContent button.primary').click();
  assert.match(await page.locator("#toolContent .tool-total").textContent(),/1,200/);
  await page.locator(".tool-back").click();
  await page.getByRole("button",{name:"Bills",exact:true}).click();
  await page.locator('#toolContent [name="name"]').fill("Internet");
  await page.locator('#toolContent [name="amount"]').fill("500");
  await page.locator('#toolContent [name="due"]').fill("2026-12-31");
  await page.locator('#toolContent [name="monthly"]').check();
  await page.locator('#toolContent button.primary').click();
  await page.getByRole("button",{name:"Mark paid",exact:true}).click();
  assert.match(await page.locator("#toolContent .tool-record").textContent(),/2027-01-31/);
  await page.reload();
  await page.getByRole("navigation").getByRole("button",{name:"More",exact:true}).click();
  await page.getByRole("button",{name:"Portfolio",exact:true}).click();
  assert.match(await page.locator("#toolContent .tool-record").textContent(),/Test fund/);
  await page.locator(".tool-back").click();
  await page.getByRole("button",{name:"Security",exact:true}).click();
  await page.getByRole("button",{name:"Hide screen now"}).click();
  assert.equal(await page.locator("#app").getAttribute("inert"),"");
  await page.getByRole("button",{name:"Show MoneyLens"}).click();
  assert.equal(await page.locator("#app").getAttribute("inert"),null);
  if(width===393){
    await page.locator('[data-tab="orders"]').click();
    const fixture={name:"alerts.txt",mimeType:"text/plain",buffer:Buffer.from("ICICI Bank Acct XX0000 debited for Rs. 9.02 on 05-Feb-26; demo@bank credited. UPI: 000001")};
    const choose=async()=>{
      await page.click("#orders [data-bank]");
      await page.locator('.bank-sheet input[type=file]').setInputFiles(fixture);
    };
    await choose();
    await page.click(".bank-sheet [data-add]");
    await page.click("#reviewOnly");
    await page.locator(".order-entry").filter({hasText:"demo@bank"}).locator("[data-relabel]").click();
    await page.fill("[data-alias]","Example books");
    await page.selectOption(".merchant-sheet [data-category]","Education");
    await page.check("[data-remember]");
    await page.click(".merchant-sheet .primary");
    await page.reload();
    await page.click('[data-tab="orders"]');
    assert.equal(await page.locator(".order-entry").filter({hasText:"Example books"}).count(),1);
    await choose();
    await page.locator(".bank-sheet [role=status]").filter({hasText:"already imported"}).waitFor();
    assert.equal(await page.locator(".bank-list input").count(),0);
  }
  if(width===375||width===1024){
    await page.click('[data-tab="orders"]');
    await page.click('#orders [data-bank]');
    await page.click('.sms-paste summary');
    const sms="ICICI Bank Savings Account XX999 is debited for Rs 120.00 on 15-Feb-26 at 10:30:00 for payment to EXAMPLE MART from UPI App. UPI Ref. No.: 001023.";
    await page.fill(".sms-paste textarea",sms+" "+sms);
    await page.click("[data-read]");
    assert.equal(await page.locator(".bank-list input:checked").count(),1);
    await page.click(".bank-sheet [data-add]");
    const entry=page.locator(".order-entry").filter({hasText:"EXAMPLE MART"});
    await entry.locator(".tx-meta strong").click();
    for(const [name,price] of [["Plain Makhana 50 g","80"],["Salted Makhana 25 g","80"],["Soap","40"]]){
      await entry.locator("[data-add-item]").click();
      const line=entry.locator(".expense-item").last();
      await line.locator("[data-item-name]").fill(name);
      await line.locator("[data-item-price]").fill(price);
    }
    await entry.locator("[data-and-split]").click();
    await page.fill('[data-person="1"]',"Sam");
    await page.selectOption('[data-owner="1"]',"1");
    await page.check('[data-full="2"]');
    assert.equal(await page.locator(".share-summary strong").textContent(),"₹80");
    assert.ok(await page.locator(".split-sheet").evaluate(el=>el.scrollWidth<=el.clientWidth+1));
    await page.click("[data-save-split]");
    await page.reload();
    await page.click('[data-tab="orders"]');
    assert.match(await entry.locator("[data-split]").textContent(),/₹40 owed/);
    await entry.locator("[data-split]").click();
    await page.check('[data-paid="1"]');
    await page.click("[data-save-split]");
    assert.match(await entry.locator("[data-split]").textContent(),/Settled/);
    await page.click('[data-tab="insights"]');
    await page.fill("[data-unit-search]","makhana");
    assert.equal(await page.locator(".pack-row").count(),2);
    assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
  }
  if(width===393){
    await page.reload();
    await page.click('[data-tab="orders"]');
    await page.click('#orders [data-zepto]');
    const invoice=resolve("tests/fixtures/zepto-demo.pdf");
    await page.locator('.zepto-sheet input[type=file]').setInputFiles(invoice);
    await page.locator('.z-orders article').waitFor({timeout:8000});
    assert.match(await page.locator(".basket").textContent(),/Test Rice 500 g/);
    assert.ok(await page.locator(".zepto-sheet").evaluate(el=>el.scrollWidth<=el.clientWidth+1));
    assert.ok(await page.locator('.zepto-sheet [data-bank-next]').isHidden());
    await page.check('.zepto-sheet [data-next]');
    await page.click('.zepto-sheet [data-save]');
    await page.locator('.bank-sheet .sms-paste textarea').waitFor();
    await page.click('.bank-sheet [data-close]');
    await page.reload();
    await page.click('[data-tab="orders"]');
    assert.match(await page.locator('#orders [data-zepto]').textContent(),/1 waiting/);
    await page.click('#orders [data-bank]');
    await page.click('.sms-paste summary');
    await page.fill(".sms-paste textarea","ICICI Bank Savings Account XX999 is debited for Rs 100.00 on 04-Feb-26 at 11:10:00 for payment to ZEPTO MARKETPLACE from UPI App. UPI Ref. No.: 000005000001.");
    await page.click(".bank-sheet [data-read]");
    await page.click(".bank-sheet [data-add]");
    await page.reload();
    await page.click('[data-tab="orders"]');
    assert.deepEqual(await page.evaluate(()=>JSON.parse(localStorage.getItem("moneylens.transactions")).transactions.filter(t=>t.zeptoOrder).map(t=>[t.amount,t.items.length,t.items[0].quantity,t.receipt.fees])),[[100,2,2,5]]);
    await page.click('#orders [data-zepto]');
    await page.locator('.zepto-sheet input[type=file]').setInputFiles(invoice);
    await page.locator(".z-report").filter({hasText:"already included"}).waitFor({timeout:8000});
    assert.equal(await page.locator(".z-orders article").count(),0);

    // Simulate a split order with a missing invoice. Batch selection is opt-in.
    await page.evaluate(()=>{
      const ledger=JSON.parse(localStorage.getItem("moneylens.transactions"));
      const tx=ledger.transactions.find(t=>t.zeptoOrder);
      delete tx.zeptoOrder;
      delete tx.receipt;
      tx.items=[];
      tx.amount=175;
      localStorage.setItem("moneylens.transactions",JSON.stringify(ledger));
    });
    await page.reload();
    await page.click('[data-tab="orders"]');
    await page.click('#orders [data-zepto]');
    await page.locator('.zepto-sheet input[type=file]').setInputFiles(invoice);
    await page.locator(".z-batch button").waitFor();
    assert.equal(await page.locator(".z-orders select").inputValue(),"");
    await page.click(".z-batch button");
    assert.ok(await page.locator(".z-orders select").inputValue());
    await page.click(".zepto-sheet [data-save]");
    assert.deepEqual(await page.evaluate(()=>JSON.parse(localStorage.getItem("moneylens.transactions")).transactions.filter(t=>t.zeptoOrder).map(t=>[t.amount,t.items.length])),[[175,2]]);
  }
  console.log("WebKit layout and expense interactions passed at "+width+"px");
  await context.close();
 }
}finally{if(browser)await browser.close();await new Promise(r=>server.close(r));}
