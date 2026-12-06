import assert from "node:assert/strict";
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { resolve, extname } from "node:path";
import { webkit } from "playwright";
const root=resolve("web");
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
 for(const width of [320,375,393,430,1024]){
  const context=await browser.newContext({viewport:{width,height:820},isMobile:width<700,hasTouch:width<700,deviceScaleFactor:2,serviceWorkers:"block"});
  const page=await context.newPage();
  await page.goto("http://127.0.0.1:"+server.address().port);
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
  assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),width+"px editor overflow");
  await page.locator("[data-expense-mode=import] button[type=submit]").click();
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
  await page.locator('[data-tab="dashboard"]').click();
  await page.getByRole("button",{name:"Household plan"}).click();
  await page.locator('[data-path="people.0.income"]').fill("80000");
  await page.locator('[data-path="people.1.income"]').fill("200000");
  await page.locator('[data-path="costs.0.amount"]').fill("100000");
  assert.match(await page.locator("[data-shares]").textContent(),/28,571.43/);
  await page.getByRole("button",{name:"Save household plan"}).click();
  await page.reload();
  await page.getByRole("button",{name:"Household plan"}).click();
  assert.equal(await page.locator('[data-path="costs.0.amount"]').inputValue(),"100000");
  console.log("WebKit layout and expense interactions passed at "+width+"px");
  await context.close();
 }
}finally{if(browser)await browser.close();await new Promise(r=>server.close(r));}
