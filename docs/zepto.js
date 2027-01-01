// Text-layer Zepto invoices only. No document rendering, external links or OCR.
(() => {
  const cents = value => Math.round(value * 100);
  function money(s) {
    if (!/^\d[\d,]*\.\d{2}$/.test(s || "")) throw Error("Missing price");
    const value = cents(Number(s.replaceAll(",", "")));
    if (!Number.isSafeInteger(value)) throw Error("Invalid price");
    return value;
  }

  function parse(pages) {
    const all = pages.flat();
    const field = re => {
      const values = new Set(all.map(t => re.exec(t.s)?.[1]).filter(Boolean));
      if (values.size !== 1) throw Error("Expected a single invoice per PDF");
      return values.values().next().value;
    };
    const number = field(/^Invoice No\.?\s*:\s*([A-Z0-9/-]+)$/i);
    const order = field(/^Order No\.?\s*:\s*([A-Z0-9-]+)$/i);
    const dateText = field(/^Date\s*:\s*(\d{2}-\d{2}-\d{4})$/i);
    if (!number || !order || !dateText || !all.some(t=>/\bzepto\b/i.test(t.s))) throw Error("Unsupported invoice");
    const date = dateText.split("-").reverse().join("-");
    if (new Date(date).toISOString().slice(0,10)!==date) throw Error("Invalid date");
    const items=[];
    let subtotal, total, fees=0;
    for (const page of pages) {
      // PDF.js supplies text runs in table cell order, including wrapped names.
      // Identify the columns by their headers, not hardcoded page positions.
      const header=page.find(t=>/^Description$/i.test(t.s));
      const column=(name)=>page.find(t=>t.s===name && Math.abs(t.y-header.y)<16);
      if(header){
        const serial=column("SR"), qty=column("Qty"), amount=column("Total"), hsn=column("HSN");
        if(!serial||!qty||!amount||!hsn) throw Error("Unrecognised columns");
        const starts=page.reduce((out,t,i)=>{
          if(t.y>header.y && Math.abs(t.x-serial.x)<6 && /^\d+$/.test(t.s))out.push(i);
          return out;
        },[]);
        for(let i=0;i<starts.length;i++){
          const row=page.slice(starts[i],starts[i+1]);
          const at=col=>row.find(t=>Math.abs(t.x-col.x)<7&&Math.abs(t.y-row[0].y)<3)?.s;
          if(Number(row[0].s)!==items.length+1 || !/^\d{4,8}$/.test(at(hsn)||""))throw Error("Incomplete table");
          const count=Number(at(qty)), price=money(at(amount));
          const description=row.slice(1,row.findIndex(t=>Math.abs(t.x-hsn.x)<7))
            .filter(t=>Math.abs(t.x-header.x)<10).map(t=>t.s).join(" ")
            .replace(/\s*\|\s*/g," | ").replace(/\s+/g," ").trim();
          if(!description||description.length>450||!Number.isSafeInteger(count)||count<1||price<=0)throw Error("Incomplete product row");
          items.push({name:description,quantity:count,price:price/100});
        }
      }
      for(const label of page){
        if(!/^(Item Total|Invoice Value|.+ (Fee|Charge)s? \(Inclusive of Taxes\))$/i.test(label.s))continue;
        const right=page.filter(t=>t.x>label.x&&Math.abs(t.y-label.y)<3).sort((a,b)=>b.x-a.x)[0];
        const value=money(right?.s);
        if(/^Item Total$/i.test(label.s)){
          if(subtotal!==undefined)throw Error("Multiple item totals");
          subtotal=value;
        }
        else if(/^Invoice Value$/i.test(label.s)){
          if(total!==undefined)throw Error("Multiple invoice values");
          total=value;
        }
        else fees+=value;
      }
    }
    const sum=items.reduce((s,i)=>s+cents(i.price),0);
    if(!items.length || !total || subtotal+fees!==total || Math.abs(sum-subtotal)>items.length)
      throw Error("Item totals could not be reconciled");
    // Suborders have a letter suffix after the numeric end of the order ID.
    const group=date+"|"+order.toUpperCase().replace(/(\d)[A-Z]$/,"$1");
    return {number,order,group,date,items,subtotal,fees,total};
  }

  async function read(file) {
    if(file.size>12*1024*1024) throw Error("PDF too large");
    const pdf=await import("./vendor/pdf.js");
    pdf.GlobalWorkerOptions.workerSrc=new URL("./vendor/pdf.worker.js",document.baseURI).href;
    const task=pdf.getDocument({data:new Uint8Array(await file.arrayBuffer()),isEvalSupported:false,
      disableFontFace:true,useWorkerFetch:false,useWasm:false,verbosity:0,stopAtErrors:true});
    try{
      const doc=await task.promise;
      if(doc.numPages>30)throw Error("Too many pages");
      const pages=[];
      for(let i=1;i<=doc.numPages;i++){
        const page=await doc.getPage(i);
        const {items}=await page.getTextContent();
        pages.push(items.filter(t=>t.str?.trim()).map(t=>({
          x:t.transform[4]+t.width/2,y:page.view[3]-t.transform[5],s:t.str.trim()
        })));
        page.cleanup();
      }
      return parse(pages);
    }finally{await task.destroy();}
  }

  function product(item, infer){
    let category,subcategory;
    const name=item.name;
    if(/\b(scrub|scrubber|dishwash|laundry|cleaner|detergent|cleaning cloth|kitchen towel)\b/i.test(name)){
      category="Household";subcategory="Cleaning supplies";
    }else if(/\b(makhana|fox nuts?|chips|namkeen|popcorn)\b/i.test(name)){
      category="Groceries";subcategory="Snacks";
    }else if(/\b(paneer|eggs?|milk|curd|cheese|yogurt)\b/i.test(name)){
      category="Groceries";subcategory="Dairy & eggs";
    }else if(/\b(bread|tomato|cabbage|coriander|lemon|pepper|kiwi|papaya|onion|capsicum|chilli|broccoli|amla|mushroom|gooseberry|soft drink)\b/i.test(name)){
      category="Groceries";
    }else{
      const hint=infer(name);
      category=hint.category;
      subcategory=hint.subcategory;
    }
    return {...item,id:crypto.randomUUID(),category,subcategory:subcategory||null,confidence:"medium"};
  }
  function validPart(p) {
    return p && typeof p.number==="string" && /^[\w/-]+$/.test(p.number) && typeof p.group==="string" &&
      typeof p.date==="string" && /^\d{4}-\d\d-\d\d$/.test(p.date) && p.group.startsWith(p.date+"|") &&
      [p.total,p.fees,p.subtotal].every(v=>Number.isSafeInteger(v)&&v>=0) && p.total===p.subtotal+p.fees &&
      Array.isArray(p.items) && p.items.length>0 && p.items.every(i=>typeof i?.name==="string" &&
        Number.isSafeInteger(i.quantity) && i.quantity>0 && Number.isFinite(i.price) && i.price>0);
  }

  function merchant(t) {
    return !t.creditKind&&!t.liteTopUp&&!t.liteSummaryCount&&!t.upiPending&&!t.cardRepayment &&
      [t.merchant,t.merchantRef,t.receipt?.adapter].some(v=>/\b(?:zepto|kiranakart)\b/i.test(v||""));
  }

  function plan(transactions,parts) {
    const seen=new Set(), grouped=new Map();
    let duplicates=0;
    const linked=new Map();
    for(const t of transactions){
      if(t.zeptoOrder)linked.set(t.zeptoOrder,t);
      if(t.receipt?.adapter==="Zepto"){
        for(const id of (t.receipt.invoiceNumber||"").split(",").filter(Boolean))seen.add(id.trim().toUpperCase());
      }
    }
    for(const part of parts){
      if(!validPart(part))throw Error("Incomplete invoice data");
      const key=part.number.toUpperCase();
      if(seen.has(key)){duplicates++;continue;}
      seen.add(key);
      if(!grouped.has(part.group))grouped.set(part.group,[]);
      grouped.get(part.group).push(part);
    }
    const groups=[];
    for(const [key,batch] of grouped){
      const existing=linked.get(key);
      const date=batch[0].date;
      const subtotal=batch.reduce((s,p)=>s+p.subtotal,existing?cents(existing.receipt.subtotal):0);
      const fees=batch.reduce((s,p)=>s+p.fees,existing?cents(existing.receipt.fees):0);
      const total=subtotal+fees;
      // Older encrypted transfers carried invoice totals and item rows but no
      // invoice IDs. A match here must never append the same basket again.
      const lines=batch.flatMap(p=>p.items);
      const signature=items=>items.map(i=>i.quantity+"x"+cents(i.price)).sort().join("|");
      if(!existing && transactions.some(t=>t.date===date && t.receipt?.adapter==="Zepto" &&
        !t.receipt.invoiceNumber && cents(t.receipt.subtotal)===subtotal &&
        cents(t.receipt.fees)===fees && signature(t.items||[])===signature(lines))){
        duplicates+=batch.length;
        continue;
      }
      const candidates=transactions.filter(t=>{
        if(t.split||!merchant(t))return false;
        if(existing)return t===existing;
        return !t.items?.length && !t.zeptoOrder && !t.receipt &&
          Math.abs(Date.parse(t.date)-Date.parse(date))<=86400000;
      }).map(t=>({tx:t,diff:cents(t.amount)-total})).sort((a,b)=>Math.abs(a.diff)-Math.abs(b.diff));
      // Never assume missing items are a discount. A small reduction on a bank
      // debit is plausible when several sub-invoices make up the basket.
      const near=candidates.filter(({tx,diff})=>tx.date===date && (
        Math.abs(diff)<=100 ||
        (tx.bankFingerprint && diff<0 && -diff<=Math.min(2000,total*0.02) &&
         (existing || batch.some(p=>/\dA$/i.test(p.order))))));
      groups.push({key,date,batch,existing,subtotal,fees,total,lines,candidates,near});
    }
    const reserved=new Set();
    for(const g of groups){
      // Require a unique match in both directions, independent of file order.
      const id=g.near.length===1?g.near[0].tx.id:null;
      if(id&&!groups.some(other=>other!==g && other.near.some(c=>c.tx.id===id))){
        g.target=id;
        reserved.add(id);
      }
    }
    for(const g of groups){
      // A payment already matched to another order isn't a fallback for this one.
      g.candidates=g.candidates.filter(c=>c.tx.id===g.target||!reserved.has(c.tx.id));
      const sameDay=g.candidates.filter(c=>c.tx.date===g.date);
      if(!g.target && sameDay.length===1 && !groups.some(other=>other!==g && !other.target &&
        other.date===g.date && other.candidates.some(c=>c.tx===sameDay[0].tx)))g.suggestion=sameDay[0];
    }
    return {groups,duplicates};
  }

  function apply(transactions,groups,choices,infer) {
    const pending=[],changes=new Map();
    for(const [index,g] of groups.entries()){
      const id=choices[index];
      if(id==="skip")continue;
      if(!id){pending.push(...g.batch);continue;}
      const match=g.candidates.find(c=>c.tx.id===id);
      if(!match || changes.has(id) || !transactions.includes(match.tx))throw Error("Choose a different payment for each order.");
      const {tx,diff}=match;
      const items=[...(tx.items||[]),...g.lines.map(i=>product(i,infer))];
      const warnings=[];
      if(diff)warnings.push("Payment is ₹"+(Math.abs(diff)/100).toFixed(2)+(diff>0?" above":" below")+" the invoice total. Check for other invoices or adjustments.");
      const rounding=items.reduce((s,i)=>s+cents(i.price),0)-g.subtotal;
      if(rounding)warnings.push("Item lines differ from the printed subtotal by ₹"+(Math.abs(rounding)/100).toFixed(2)+".");
      const invoiceNumber=[g.existing?.receipt.invoiceNumber,...g.batch.map(p=>p.number)].filter(Boolean).join(", ");
      changes.set(id,{...tx,items,zeptoOrder:g.key,receipt:{adapter:"Zepto",invoiceNumber,
        subtotal:g.subtotal/100,fees:g.fees/100,warnings}});
    }
    return {transactions:transactions.map(t=>changes.get(t.id)||t),pending,matched:changes.size};
  }
  globalThis.MoneyLensZepto={parse,read,validPart,plan,apply};
})();
