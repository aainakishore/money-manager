// Amazon India order summaries. All money is in paise until attached to a debit.
(() => {
  const fail=()=>{throw Error("Could not verify order and totals");};
  function day(text){
    const m=text.match(/\b(\d{1,2})[\s./-]+([a-z]+|\d{1,2})[\s./-]+(\d{4})\b/i);
    if(!m)fail();
    const month=Number(m[2])||"jan feb mar apr may jun jul aug sep oct nov dec".split(" ").indexOf(m[2].slice(0,3).toLowerCase())+1;
    const date=[m[3],String(month).padStart(2,"0"),m[1].padStart(2,"0")].join("-");
    if(new Date(date).toISOString().slice(0,10)!==date)fail();
    return date;
  }
  function prices(text,ocr){
    const match=text.replaceAll(",","").match(/(\d+\.\d{2})\s*$/);
    if(!match)fail();
    const value=match[1],choices=[value];
    // OCR may combine the rupee sign with the amount. Consider both readings
    // but only accept a unique solution to all printed accounting identities.
    if(ocr && /^[237]\d/.test(value))choices.push(value.slice(1));
    return choices.map(s=>Math.round(Number(s)*100)).filter(Number.isSafeInteger);
  }
  function identify(text){
    const id=text.match(/Order\s*(?:Number|No\.?|ID|#)\s*[:#]?\s*(\d{3}-\d{7}-\d{7})\b/i)?.[1];
    const placed=text.match(/Order\s*(?:placed|Date)\s*[:\-]?\s*(\d{1,2}[\s./-]+(?:[a-z]+|\d{1,2})[\s./-]+\d{4})/i);
    if(!id||!placed)fail();
    return {id,date:day(placed[1])};
  }
  function summary(head,bill,products,ocr=false){
    const info=identify(head);
    if(!/Order Summary/i.test(head+bill)||!products.length||products.length>80)fail();
    const fields=bill.split(/\n/).map(s=>s.trim());
    function amounts(pattern,optional=false){
      const hits=fields.filter(s=>pattern.test(s));
      if(!hits.length&&optional)return [0];
      if(hits.length!==1)fail();
      return prices(hits[0],ocr);
    }
    const goods=amounts(/subtotal/i),shipping=amounts(/^shipping/i,true),
      fee=amounts(/^marketplace fee/i,true),discount=amounts(/^(?:promotion applied|discount)/i,true),
      totals=amounts(/^total\s*:/i,true),grand=amounts(/^grand total/i);
    const solutions=[];
    let budget=30000;
    for(const subtotal of goods)for(const delivery of shipping)for(const charge of fee)
      for(const promo of discount)for(const total of grand){
        if(!total||!subtotal||total+promo!==subtotal+delivery+charge||
           (totals[0]&&!totals.includes(total+promo)))continue;
        const lines=[];
        function solve(i,remaining){
          if(--budget<0||solutions.length>1)fail();
          if(i===products.length){
            if(remaining)return;
            // Treat a shipping waiver as a fee reduction. Allocate product
            // discounts proportionally, reconciling fractional paise cumulatively.
            const waiver=promo===delivery?delivery:0;
            const net=subtotal-promo+waiver;
            let gross=0,used=0;
            const items=lines.map(line=>{
              gross+=line.cost;
              const through=Math.round(gross*net/subtotal);
              const cost=through-used;
              used=through;
              return {...line,cost};
            });
            solutions.push({...info,items,total,fees:delivery+charge-waiver,discount:promo});
            return;
          }
          const product=products[i];
          for(const unit of product.prices){
            if(unit<=0)continue;
            for(let q=product.quantity||1;q<=(product.quantity||12)&&q*unit<=remaining;q++){
              lines.push({name:product.name,quantity:q,cost:unit*q});
              solve(i+1,remaining-unit*q);
              lines.pop();
            }
          }
        }
        solve(0,subtotal);
      }
    if(solutions.length!==1 || !valid(solutions[0]))fail();
    return solutions[0];
  }

  function valid(p){
    return !!p&&typeof p.id==="string"&&typeof p.date==="string"&&/^\d{3}-\d{7}-\d{7}$/.test(p.id)&&/^\d{4}-\d\d-\d\d$/.test(p.date)&&
      Number.isFinite(Date.parse(p.date))&&new Date(p.date).toISOString().slice(0,10)===p.date&&
      (p.discount==null||Number.isSafeInteger(p.discount)&&p.discount>=0)&&
      Number.isSafeInteger(p.total)&&p.total>0&&Number.isSafeInteger(p.fees)&&p.fees>=0&&
      Array.isArray(p.items)&&p.items.length>0&&p.items.length<=100&&p.items.every(i=>typeof i?.name==="string"&&
        i.name.trim()&&i.name.length<=500&&Number.isSafeInteger(i.quantity)&&i.quantity>0&&i.quantity<=10000&&Number.isSafeInteger(i.cost)&&i.cost>0)&&
      p.items.reduce((s,i)=>s+i.cost,p.fees)===p.total;
  }

  async function createReader(){
    const base=new URL("./vendor/",document.baseURI).href;
    if(!window.Tesseract)await new Promise((resolve,reject)=>{
      const script=document.createElement("script");
      script.src=base+"tesseract.min.js";script.onload=resolve;script.onerror=reject;
      document.head.append(script);
    });
    return Tesseract.createWorker("eng",1,{workerPath:base+"worker.min.js",workerBlobURL:false,
      corePath:base+"tesseract-core-lstm.wasm.js",langPath:base,cacheMethod:"none"});
  }
  // Amazon's image-only, US Letter order summary export. Crop out the shipping
  // address and card details. Blue product titles separate purchases from notices.
  async function scan(page,reader){
    const viewport=page.getViewport({scale:3.5});
    if(viewport.width>2600||viewport.height>3600||Math.abs(viewport.width/viewport.height-612/792)>.01)fail();
    const canvas=document.createElement("canvas");
    canvas.width=viewport.width;canvas.height=viewport.height;
    try{
      await page.render({viewport,canvasContext:canvas.getContext("2d")}).promise;
      async function zone(x,y,width,height,lines=false){
        const c=document.createElement("canvas"),scale=canvas.width/760;
        c.width=width*scale;c.height=height*scale;
        const ctx=c.getContext("2d",{willReadFrequently:true});
        ctx.drawImage(canvas,-x*scale,-y*scale);
        const {data}=await reader.recognize(c,{}, {blocks:lines,text:true});
        if(!lines)return data.text;
        return data.blocks.flatMap(b=>b.paragraphs.flatMap(p=>p.lines.map(line=>{
          const {x0,x1,y0,y1}=line.bbox;
          const rgb=ctx.getImageData(x0,y0,x1-x0,y1-y0).data;
          let blue=0;
          for(let i=0;i<rgb.length;i+=4)if(rgb[i+2]-rgb[i]>50)blue++;
          return {text:line.text.trim(),title:blue>35};
        })));
      }
      const head=await zone(39,45,630,70);
      identify(head);
      const bill=await zone(490,128,228,123);
      const lines=await zone(133,269,563,695,true);
      const products=[];
      let title=[],sold=false;
      for(const l of lines){
        if(/^sold by/i.test(l.text)){sold=true;continue;}
        if(sold && /\d+\.\d{2}$/.test(l.text)){
          if(!title.length)fail();
          products.push({name:title.join(" ").replace(/^\|\s*/,""),prices:prices(l.text,true)});
          title=[];sold=false;
        }else if(l.title&&!sold)title.push(l.text);
      }
      if(sold||title.length)fail();
      return summary(head,bill,products,true);
    }finally{canvas.width=canvas.height=0;}
  }

  function textSummary(text){
    const lines=text.split("\n").map(s=>s.trim()).filter(Boolean);
    const products=[];
    for(let i=1;i<lines.length-1;i++){
      if(!/^sold by/i.test(lines[i]))continue;
      const m=lines[i-1].match(/^(?:(\d+)\s*[x×]\s*)?(.+)$/i);
      products.push({name:m[2],quantity:Number(m[1])||undefined,prices:prices(lines[i+1],false)});
    }
    return summary(text,text,products);
  }

  // Text-layer Amazon India tax invoices. Locate rows by the printed table
  // headings and row numbers, and require their gross amounts to reconcile.
  function taxInvoice(text,cells){
    const info=identify(text);
    if(!/amazon/i.test(text)||!/tax invoice/i.test(text)||/credit note/i.test(text))fail();
    const title=cells.find(c=>/^description$/i.test(c.s));
    if(!title)fail();
    const headings=cells.filter(c=>Math.abs(c.y-title.y)<26);
    const qty=headings.find(c=>/^qty\.?$|^quantity$/i.test(c.s));
    const amount=headings.filter(c=>/^(?:total(?: amount)?|amount)$/i.test(c.s)).sort((a,b)=>b.x-a.x)[0];
    const serial=headings.find(c=>/^sl\.?(?: no\.?)?$|^no\.?$/i.test(c.s)&&c.x<title.x);
    const unit=headings.find(c=>/^unit(?: price)?$/i.test(c.s));
    if(!qty||!amount||!serial||!unit||amount.x<=qty.x)fail();
    const bottom=cells.find(c=>/^total\s*:$/i.test(c.s)&&c.y>title.y+10);
    if(!bottom)fail();
    const right=group=>group.filter(c=>c.x>qty.x&&/\d\.\d{2}$/.test(c.s))
      .sort((a,b)=>b.x-a.x)[0];
    const total=prices(right(cells.filter(c=>Math.abs(c.y-bottom.y)<7))?.s||"",false)[0];
    const region=cells.filter(c=>c.y>title.y+6&&c.y<bottom.y-5);
    const starts=region.filter(c=>Math.abs(c.x-serial.x)<12&&/^\d+\.?$/.test(c.s)).sort((a,b)=>a.y-b.y);
    const items=[];
    let fees=0;
    starts.forEach((start,i)=>{
      if(Number(start.s)!==i+1)fail();
      const row=region.filter(c=>c.y>=start.y-4&&c.y<(starts[i+1]||bottom).y-5);
      const costCell=right(row);
      const count=Number(row.find(c=>Math.abs(c.x-qty.x)<11&&/^\d+$/.test(c.s))?.s);
      const name=row.filter(c=>c.x>serial.x+12&&c.x<unit.x-10).map(c=>c.s).join(" ").split(/\s*(?:\||HSN:|SKU:)/i)[0].trim();
      if(!costCell||Math.abs(amount.x-costCell.x)>32||!name||/-\s*[₹\d]/.test(costCell.s))fail();
      const cost=prices(costCell.s,false)[0];
      if(/^(?:shipping|delivery|marketplace fee)/i.test(name))fees+=cost;
      else items.push({name,quantity:count,cost});
    });
    const part={...info,items,total,fees,discount:0};
    if(!valid(part))fail();
    return part;
  }

  async function read(file,getReader){
    if(file.size>12*1024*1024)fail();
    const pdf=await import("./vendor/pdf.js");
    pdf.GlobalWorkerOptions.workerSrc=new URL("./vendor/pdf.worker.js",document.baseURI).href;
    const task=pdf.getDocument({data:new Uint8Array(await file.arrayBuffer()),isEvalSupported:false,
      maxImageSize:16000000,disableFontFace:true,useWorkerFetch:false,useWasm:false,verbosity:0,stopAtErrors:true});
    try{
      const doc=await task.promise;
      if(doc.numPages>10)fail();
      let text="";
      const cells=[];
      for(let n=1;n<=doc.numPages;n++){
        const page=await doc.getPage(n);
        const {items}=await page.getTextContent();
        if(cells.length+items.length>15000||text.length+items.reduce((n,t)=>n+(t.str?.length||0),0)>250000)fail();
        if(!items.some(t=>t.str?.trim())){
          if(doc.numPages!==1)fail();
          return await scan(page,await getReader());
        }
        for(const item of items)if(item.str?.trim())cells.push({s:item.str.trim(),
          x:item.transform[4]+item.width/2,y:page.view[3]-item.transform[5]});
        text+=items.map(i=>(i.str||"")+(i.hasEOL?"\n":" ")).join("")+"\n";
      }
      if(new Set(text.match(/\b\d{3}-\d{7}-\d{7}\b/g)).size!==1)fail();
      if(/tax invoice/i.test(text)){
        if(doc.numPages!==1)fail();
        return taxInvoice(text,cells);
      }
      return textSummary(text);
    }finally{await task.destroy();}
  }
  const cents=v=>Math.round(v*100);
  function amazon(t){
    return !t.creditKind&&!t.liteFundingID&&!t.liteTopUp&&!t.liteSummaryCount&&!t.upiPending&&!t.cardRepayment&&
      [t.merchant,t.merchantRef,t.receipt?.adapter].some(m=>/\b(?:amazon|amzn)\b/i.test(m||"")&&!/\b(?:cred|ccbp|card payment)\b/i.test(m));
  }
  // Only infer a group if the subset is unique for the payment AND no order
  // in it belongs to a second solution. Large batches remain manually selectable.
  function plan(transactions,parts){
    const payments=transactions.filter(amazon);
    const seen=new Set(transactions.flatMap(t=>t.receipt?.adapter==="Amazon"?
      String(t.receipt.invoiceNumber||"").match(/\d{3}-\d{7}-\d{7}/g)||[]:[]));
    const orders=[];
    let duplicates=0;
    for(const part of parts){
      if(!valid(part))fail();
      if(seen.has(part.id)){duplicates++;continue;}
      seen.add(part.id);
      orders.push({part,candidates:payments.filter(t=>!t.items?.length&&!t.receipt&&!t.split&&
        cents(t.amount)>=part.total&&Math.abs(Date.parse(part.date)-Date.parse(t.date))<=86400000)});
    }
    const possible=new Map(),blocked=new Set();
    for(const tx of payments){
      const legacy=tx.receipt?.adapter==="Amazon"&&!tx.receipt.invoiceNumber;
      const amount=cents(tx.amount);
      const batch=orders.filter(o=>o.part.date===tx.date&&o.part.total<=amount&&(legacy||o.candidates.includes(tx)));
      if(batch.length>16){batch.forEach(o=>blocked.add(o));continue;}
      const selected=[];
      function subsets(index,remaining){
        if(!remaining){
          if(legacy){
            const signature=lines=>lines.map(([qty,price])=>qty+"x"+price).sort().join(",");
            if(signature(selected.flatMap(o=>o.part.items.map(i=>[i.quantity,i.cost])))===
               signature((tx.items||[]).map(i=>[i.quantity,cents(i.price)])))selected.forEach(o=>o.known=true);
          }else{
            for(const order of selected){
              if(!possible.has(order))possible.set(order,[]);
              possible.get(order).push(tx);
            }
          }
          return;
        }
        for(let i=index;i<batch.length;i++){
          if(batch[i].part.total>remaining)continue;
          selected.push(batch[i]);subsets(i+1,remaining-batch[i].part.total);selected.pop();
        }
      }
      subsets(0,amount);
    }
    const available=orders.filter(o=>!o.known);
    duplicates+=orders.length-available.length;
    for(const t of payments){
      const group=orders.filter(o=>possible.get(o)?.includes(t));
      if(group.length && group.every(o=>!o.known&&!blocked.has(o)&&possible.get(o).length===1)&&
         group.reduce((n,o)=>n+o.part.total,0)===cents(t.amount)){
        for(const o of group)o.target=t.id;
      }
    }
    return {orders:available,duplicates};
  }

  function selection(orders,choices){
    const groups=new Map(),pending=[];
    orders.forEach(({part,candidates},i)=>{
      const id=choices[i];
      if(!id)pending.push(part);
      else if(id!=="skip"){
        const tx=candidates.find(t=>t.id===id);
        if(!tx)fail();
        if(!groups.has(id))groups.set(id,{tx,parts:[],total:0});
        const group=groups.get(id);
        group.parts.push(part);
        group.total+=part.total;
      }
    });
    return {groups,pending,balanced:[...groups.values()].every(g=>g.total===cents(g.tx.amount))};
  }

  function apply(transactions,orders,choices,infer){
    const {groups,pending,balanced}=selection(orders,choices);
    if(!balanced)throw Error("Selected orders must equal the payment.");
    for(const {tx} of groups.values()){
      if(!transactions.includes(tx)||tx.items?.length||tx.split||tx.receipt)throw Error("History changed. Reopen invoices.");
    }
    const next=transactions.map(tx=>{
      if(!groups.has(tx.id))return tx;
      const {parts,total}=groups.get(tx.id);
      const items=parts.flatMap(p=>p.items.map(i=>{
        const {category,subcategory}=infer(i.name);
        return {id:crypto.randomUUID(),name:i.name,price:i.cost/100,quantity:i.quantity,category,subcategory:subcategory||null,confidence:"medium"};
      }));
      const fees=parts.reduce((s,p)=>s+p.fees,0);
      return {...tx,items,receipt:{adapter:"Amazon",invoiceNumber:parts.map(p=>p.id).join(", "),
        subtotal:(total-fees)/100,fees:fees/100,warnings:parts.map(p=>"Order …"+p.id.slice(-5)+" · ₹"+(p.total/100).toFixed(2)+
        (p.discount?" after ₹"+(p.discount/100).toFixed(2)+" promotion":""))}};
    });
    return {transactions:next,pending,matched:groups.size};
  }

  globalThis.MoneyLensAmazon={read,createReader,valid,summary,textSummary,taxInvoice,plan,apply,selection};
})();
