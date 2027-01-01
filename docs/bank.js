// Local, read-only extraction of confirmed ICICI bank alerts. Never execute RTF
// fields, resolve URLs, or carry the message body into the transaction store.
(() => {
  function plainText(source) {
    if (source.length > 2_000_000) throw Error("Choose a text file under 2 MB.");
    if (!source.trimStart().startsWith("{\\rtf")) return source;
    const stack = [];
    let hidden = false, out = "";
    const tokens = /\{|\}|\\(?:'[\da-f]{2}|[a-z]+-?\d* ?|[\s\S])|[^{}\\]+/gi;
    for (const [part] of source.matchAll(tokens)) {
      if (part === "{") { stack.push(hidden); continue; }
      if (part === "}") { hidden = stack.pop() ?? false; continue; }
      if (/^\\(?:\*|(?:fonttbl|colortbl|stylesheet|info|field|object|pict|header|footer|datastore|filetbl|xmlopen)\b)/i.test(part)) hidden = true;
      if (hidden) continue;
      if (!part.startsWith("\\")) out += part;
      else if (/^\\(?:par|line|tab|\r|\n|~)/.test(part)) out += " ";
      else if (/^\\'/.test(part)) out += String.fromCharCode(parseInt(part.slice(2),16));
      else if (/^\\[{}\\]/.test(part)) out += part[1];
      else if (/^\\u-?\d/.test(part)) out += String.fromCharCode(parseInt(part.slice(2),10));
    }
    return out;
  }

  function dateOf(value) {
    const [day,month,year]=value.toLowerCase().split("-");
    const n="jan feb mar apr may jun jul aug sep oct nov dec".split(" ").indexOf(month);
    const date=new Date(Date.UTC(year.length===2?2000+Number(year):Number(year),n,Number(day)));
    if(n<0 || date.getUTCDate()!==Number(day))throw Error("Check the dates in this file.");
    return date.toISOString().slice(0,10);
  }
  async function stamp(value) {
    const bytes=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(value));
    return Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,"0")).join("");
  }
  async function read(source) {
    const text=plainText(source).replace(/\s+/g," ");
    const found=[];
    function match(regex,extract) {
      for (const m of text.matchAll(regex)) {
        const [date,amount,merchant,kind,ref,count]=extract(m);
        const value=Number(amount.replaceAll(",",""));
        if(!Number.isFinite(value)||value<=0||!Number.isSafeInteger(Math.round(value*100))||!merchant.trim())continue;
        found.push({index:m.index,date:dateOf(date),amount:value,merchant:merchant.trim(),kind,ref,count});
      }
    }
    // A single paste can contain several alerts without line breaks.
    match(/\bICICI Bank (?:Savings |Current )?Account X+\d+ is debited for Rs\.?\s*([\d,]+(?:\.\d{1,2})?) on (\d{1,2}-[a-z]{3}-(?:\d{4}|\d{2}))(?: at \d{2}:\d{2}:\d{2})? for payment to ([^;]{1,90}?) from UPI App\.?\s*UPI Ref\.?\s*No\.?\s*:\s*(\d+)\b/gi,
      m=>[m[2],m[1],m[3],"UPI",m[4]]);
    match(/\bICICI Bank Acct X+\d+ debited for Rs\.? ([\d,]+(?:\.\d{1,2})?) on (\d{1,2}-[a-z]{3}-\d{2,4}); (.{1,90}?) credited\. UPI:\s*(\d+)/gi,
      m=>[m[2],m[1],m[3],"UPI",m[4]]);
    match(/\bRs\.? ([\d,]+(?:\.\d{1,2})?) (?:successfully )?debited from ICICI Bank (?:Savings Account )?X+\d+ on (\d{1,2}-[a-z]{3}-\d{2,4}) towards (.{1,90}?) (?:via UPI AutoPay mandate\s*\. RRN:|for UPI Mandate AutoPay Retrieval Ref No\.|for UPI Mandate (?:MerchantMandate|UPI Mandate) with Ref No\.?)\s*(\d+)/gi,
      m=>[m[2],m[1],m[3],"AutoPay",m[4]]);
    match(/\bICICI Bank Account X+\d+ credited:\s*Rs\.? ([\d,]+(?:\.\d{1,2})?) on (\d{1,2}-[a-z]{3}-\d{2,4})\. Info (.{1,120}?)\. Available Balance/gi,m=>{
      const info=m[3], sender=/^NEFT-/i.test(info)?info.split("-").slice(2).join("-"):info.split("*")[1];
      return [m[2],m[1],sender||"Bank transfer","Credit",info];
    });
    match(/\bAcct X+\d+ is credited with Rs\.? ([\d,]+(?:\.\d{1,2})?) on (\d{1,2}-[a-z]{3}-\d{2,4}) from (.{1,90}?)\. UPI:\s*(\d+)/gi,
      m=>[m[2],m[1],m[3],"Credit",m[4]]);
    match(/\b(?:Rs\.?|INR) ([\d,]+(?:\.\d{1,2})?) spent (?:on|using) ICICI Bank Card X+\d+ on (\d{1,2}-[a-z]{3}-\d{2,4}) (?:at|on) (.{1,90}?)\. Avl/gi,
      m=>[m[2],m[1],m[3],"Card"]);
    match(/\brefund of Rs\.? ([\d,]+(?:\.\d{1,2})?) credited to (?:your )?ICICI Bank Credit Card X+\d+ on (\d{1,2}-[a-z]{3}-\d{2,4})/gi,m=>{
      const lead=text.slice(Math.max(0,m.index-60),m.index).trim();
      const name=lead.match(/(?:^|[.\d] )([A-Z][A-Z &-]{2,30})$/)?.[1];
      return [m[2],m[1],name||"Card refund","Refund"];
    });
    match(/\bcarried out (\d+) transactions? worth Rs\.? ([\d,]+(?:\.\d{1,2})?) using your UPI Lite Wallet\/s on (\d{1,2}-[a-z]{3}-\d{2,4})-ICICI Bank/gi,
      m=>[m[3],m[2],"UPI Lite","Lite",null,Number(m[1])]);
    // A card bill acknowledgement describes the other side of a payment.
    // It is neither income nor a second expense. Don't infer a link by amount alone.
    const receipts=[...text.matchAll(/\bPayment of Rs\.?\s*([\d,]+(?:\.\d{1,2})?) has been received on your ICICI Bank Credit Card X+\d+ through Bharat Bill Payment System on (\d{1,2}-[a-z]{3}-\d{2,4})\b/gi)]
      .map(m=>({amount:Number(m[1].replaceAll(",","")),date:dateOf(m[2])}));
    const seen=new Set(),rows=[];
    for(const {date,amount,merchant,kind,ref,count} of found.sort((a,b)=>a.index-b.index)){
      const fingerprint=await stamp(JSON.stringify([kind,date,amount,ref||merchant.toLowerCase(),count]));
      if(seen.has(fingerprint))continue;
      seen.add(fingerprint);
      const creditKind=kind==="Refund"?"Refund":kind==="Credit"?"Other credit":null;
      rows.push({id:crypto.randomUUID(),merchant,date,amount,source:"paymentNotification",items:[],
        bankFingerprint:fingerprint,bankChannel:kind,...(count?{liteSummaryCount:count,paymentApp:"UPI Lite summary · "+count}:{}),...(creditKind?{creditKind}:{})});
    }
    for(const row of rows){
      if(row.bankChannel!=="AutoPay"||!/^CRED CCBP$/i.test(row.merchant))continue;
      const same=t=>t.date===row.date && t.amount===row.amount;
      if(receipts.filter(same).length===1 && rows.filter(t=>same(t)&&/^CRED CCBP$/i.test(t.merchant)).length===1)
        row.cardRepayment=true;
    }
    return {rows,repeated:found.length-rows.length,acknowledgements:receipts.length};
  }
  function review(rows,existing) {
    const prior=new Map(existing.filter(t=>t.bankFingerprint).map(t=>[t.bankFingerprint,t]));
    const ids=new Map(existing.map(t=>[t.id?.toLowerCase(),t]));
    // Preserve distinct payments of the same value. Only match each manual entry once.
    const manual=existing.filter(t=>!t.bankFingerprint && !t.liteTopUp && !t.liteFundingID);
    return rows.map(row=>{
      const exact=prior.get(row.bankFingerprint)||ids.get(row.id.toLowerCase());
      if(exact){
        // A prior import may have had just one part of the order. Only fill
        // the missing lines for the same bank payment with matching invoices.
        if(row.receipt?.adapter==="Zepto" && exact.receipt?.adapter==="Zepto" &&
          exact.bankFingerprint===row.bankFingerprint && exact.date===row.date && exact.amount===row.amount &&
          !exact.split && !exact.upiPending && !exact.creditKind && !exact.liteFundingID &&
          exact.items?.length && row.items?.length>exact.items.length){
          const ids=(r)=>String(r.invoiceNumber||"").split(",").map(id=>id.trim()).filter(Boolean);
          const old=ids(exact.receipt),incoming=ids(row.receipt);
          if(old.length && old.every(id=>incoming.includes(id))){
            const missing=[...row.items];
            const covered=exact.items.every(item=>{
              const i=missing.findIndex(next=>item.quantity===next.quantity && item.price===next.price &&
                item.name.toLowerCase().trim()===next.name.toLowerCase().trim());
              if(i<0)return false;
              missing.splice(i,1);
              return true;
            });
            if(covered)return {row:{...row,items:[...exact.items,...missing]},attach:exact};
          }
        }
        if(row.items?.length && !exact.items?.length && !exact.split && !exact.creditKind && !exact.upiPending &&
          !exact.liteTopUp && !exact.liteFundingID && !exact.liteSummaryCount && exact.date===row.date &&
          Math.round(exact.amount*100)===Math.round(row.amount*100))return {row,attach:exact};
        return {row,known:true};
      }
      const index=manual.findIndex(t=>t.date===row.date && Math.round(t.amount*100)===Math.round(row.amount*100)
        && Boolean(t.creditKind)===Boolean(row.creditKind) && Boolean(t.liteSummaryCount)===Boolean(row.liteSummaryCount));
      return {row,possible:index<0?null:manual.splice(index,1)[0]};
    });
  }
  globalThis.MoneyLensBank={read,review};
})();
