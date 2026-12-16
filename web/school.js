/* Interactive market school. All examples are hypothetical and independent of the ledger. */
(() => {
  const modules = [
    ["Stock market basics", "introduction-to-stock-markets"],
    ["Technical analysis", "technical-analysis"],
    ["Fundamental analysis", "fundamental-analysis"],
    ["Futures", "futures-trading"],
    ["Options theory", "option-theory"],
    ["Option strategies", "option-strategies"],
    ["Markets and taxation", "markets-and-taxation"],
    ["Currencies, commodities & bonds", "commodities-currency-government-securities"],
    ["Risk management", "risk-management"],
    ["Trading systems", "trading-systems"],
    ["Personal finance & funds", "personalfinance"],
    ["Trading psychology", "innerworth"],
    ["Financial modelling", "financial-modelling"],
    ["Insurance", "insurance"],
    ["Sector analysis", "sector-analysis"],
    ["Social stock exchanges", "social-stock-exchanges-sses"],
    ["National Pension System", "national-pension-scheme"]
  ];
  const money = n => (n < 0 ? "−" : "") + "₹" + Math.abs(n).toLocaleString("en-IN", {maximumFractionDigits:2});
  const percent = n => Number(n.toFixed(2)) + "%";
  const mint = "#32b998", plum = "#9282ed", coral = "#f57960", gold = "#ffc961", ink = "#202538";
  const colour = n => n < 0 ? coral : mint;
  const rect = (x,y,width,height,fill,r=6) => `<rect x="${x}" y="${y}" width="${width}" height="${height}" rx="${r}" fill="${fill}"/>`;
  const line = (x,y,x2,y2,stroke=ink,dash="") => `<line x1="${x}" y1="${y}" x2="${x2}" y2="${y2}" stroke="${stroke}" stroke-width="1.6" stroke-dasharray="${dash}"/>`;
  const label = (x,y,value,size=14,anchor="middle",fill=ink) =>
    `<text x="${x}" y="${y}" font-size="${size}" text-anchor="${anchor}" fill="${fill}">${value}</text>`;
  const dot = (x,y,fill,r=6) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${ink}" stroke-width="1.5"/>`;
  const path = (points,stroke,width=3) => `<polyline points="${points.join(" ")}" fill="none" stroke="${stroke}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"/>`;
  const axis = y => line(22,y,418,y,"#bcbdb9","4 4");

  // Diagrams share a 440 × 240 coordinate space and keep their labels at phone scale.
  function bars(rows, format=money) {
    const max = Math.max(1,...rows.map(row => Math.abs(row[1])));
    return rows.map(([name,value,fill],i) => {
      const y = 36 + i * (204 / rows.length);
      const width = 390 * Math.abs(value) / max;
      return label(25,y,name,16,"start") + label(415,y,format(value),17,"end") +
        rect(25,y+10,390,20,"#e1e0d9") + rect(25,y+10,width,20,fill || colour(value));
    }).join("");
  }

  function ring(left,right,a,b,format=money) {
    const share = left / (left + right || 1);
    return `<circle cx="126" cy="119" r="82" stroke="${plum}" fill="none" stroke-width="32"/>
      <circle cx="126" cy="119" r="82" transform="rotate(-90 126 119)" stroke="${mint}" stroke-width="32" fill="none" pathLength="100" stroke-dasharray="${share*100} 100"/>` +
      label(126,116,percent(100*share),23) + label(126,139,a,13) +
      dot(257,68,mint) + label(273,73,a,15,"start") + label(257,102,format(left),19,"start") +
      dot(257,143,plum) + label(273,148,b,15,"start") + label(257,177,format(right),19,"start");
  }

  function graph(series,position,left,right,format=money,reference) {
    const values = series.concat(reference || [],0);
    const min = Math.min(...values), max = Math.max(...values);
    const y = n => 187 - (n-min) * 148 / (max-min || 1);
    const x = i => 36 + 365*i / (series.length-1);
    const points = list => list.map((n,i) => [x(i),y(n)]);
    const value = series[position];
    const selected = x(position);
    return axis(38) + axis(112) + line(28,y(0),410,y(0),"#999eaa") +
      (reference ? path(points(reference),plum,3) : "") +
      path(points(series),ink,4) + line(selected,28,selected,194,"#85828d","4 4") +
      dot(selected,y(value),colour(value),8) +
      label(Math.max(76,Math.min(selected,364)),y(value)-17,format(value),17) +
      label(25,220,left,15,"start") + label(415,220,right,15,"end");
  }

  function candle(tick) {
    const trades = [100,102,101,97,94,96,100,104,103,109,112,108,106,109,105,103];
    const seen = trades.slice(0,tick+1);
    const last = trades[tick], high = Math.max(...seen), low = Math.min(...seen);
    const y = n => 194 - (n-94)*8;
    const color = colour(last-100);
    const drawing = axis(y(100)) + axis(49) + axis(194) +
      label(23,24,"TRADES",13,"start") + label(294,24,"CANDLE",13) +
      path(seen.map((p,i)=>[25+i*14,y(p)]),ink) +
      dot(25+tick*14,y(last),color) + line(294,y(high),294,y(low)) +
      rect(275,y(Math.max(100,last)),38,Math.max(3,Math.abs(last-100)*8),color,3) +
      label(23,222,"Open ₹100",15,"start") + label(337,66,"H "+money(high),15,"start") +
      label(337,121,"C "+money(last),15,"start") + label(337,180,"L "+money(low),15,"start") +
      label(294,222,last===100?"Flat":last>100?"Up":"Down",15);
    return [drawing, `${tick+1} trades · ${money(last)} now. The wick remembers every high and low so far.`];
  }

  function depth(qty) {
    const cost = Math.min(10,qty)*100 + Math.min(10,Math.max(0,qty-10))*101 + Math.max(0,qty-20)*103;
    const rows = [100,101,103].map((price,i)=>{
      const taken = Math.min(10, Math.max(0,qty-i*10));
      const y = 66+i*51;
      return label(23,y+18,money(price),16,"start") +
        Array.from({length:10},(_,j)=>rect(96+26*j,y,21,24,j<taken?mint:"#deded8",4)).join("") +
        label(407,y+18,taken+"/10",15,"end");
    }).join("");
    return [label(23,33,"ASK",14,"start") + label(211,33,"SHARES FOR SALE",14) + label(417,33,"FILLED",14,"end") + rows,
      `${qty} shares cost ${money(cost)}. Average fill price is ${money(cost/qty)}.`];
  }

  function breadth(weight) {
    const result = weight*.1 - (100-weight)*.02;
    const split = 372*weight/100;
    return [rect(28,28,split,155,mint,9) + label(28+split/2,98,"+10%",18) + label(28+split/2,122,weight+"% wt",13) +
      Array.from({length:4},(_,i)=>{
        const w = (372-split)/2;
        const x = 33+split+(i%2)*(w+4), y=28+Math.floor(i/2)*80;
        return rect(x,y,w,75,"#ffa591") + label(x+w/2,y+43,"−2%",15);
      }).join("") + label(220,218,"4 down   ·   1 up   ·   Index "+percent(result),17),
      `One company carries ${weight}% of the weight. Its gain adds ${percent(weight*.1)} before the other four moves.`];
  }

  function average(period) {
    const prices = [94,98,104,101,110,114,113,108,104,105,99,95,106,111,115,118,109,112];
    const means = prices.map((_,i)=>{
      const window = prices.slice(Math.max(0,i-period+1),i+1);
      return window.reduce((a,b)=>a+b,0)/window.length;
    });
    const coords = (n,i) => [24+i*23,191-(n-90)*5];
    return [axis(60)+axis(120)+axis(180)+path(prices.map(coords),ink) +
      path(means.map(coords).slice(period-1),plum,5) + dot(415,coords(means.at(-1),17)[1],plum) +
      label(22,223,"Closing price",14,"start") + label(415,223,period+"-day average",15,"end","#634ec1"),
      `Latest close ₹112 · Average of the last ${period} closes is ${money(means.at(-1))}.`];
  }

  const sequence = (start,end,fn) => Array.from({length:end-start+1},(_,i)=>fn(i+start));
  const lessons = [];
  function lesson(module,id,title,control,range,format,visual,steps,question,answers,correct,why) {
    lessons.push({module,id,title,control,range,format,visual,steps,question,answers,correct,why});
  }
  const count = String;
  const years = n => n + " years";
  const shares = n => n + " shares";
  const units = n => n + " units";

  lesson(2,"candle","How a candle forms","Trade number",[1,15,1],n=>String(n+1),candle,[
    [4,"Follow the first trades","The first trade opens at ₹100. Scrub through the trades and watch the candle change colour."],
    [10,"The wick keeps a memory","The price climbed from ₹94 to ₹112. Find the thin line below the body. It marks the low."],
    [15,"Now find the close","The final price ends above the open. The body shows that gain, even though the price fell from its high."]
  ],"At trade 16, what was the highest price? ",["₹103","₹112","₹100"],1,"The high is ₹112. The close at ₹103 is the final trade.");

  lesson(1,"index","Can an index hide a sell-off?","Largest company’s weight",[10,70,5],percent,breadth,[
    [15,"Count the companies","Four shares fell and one rose. The size of each tile shows how much that share counts."],
    [35,"Change the weights","Make the green company bigger. The same five price moves can now produce a rising index."],
    [60,"Look under the surface","Breadth counts how many shares rose or fell. A weighted index also cares about their size."]
  ],"With 60% in the winner, how many companies rose?",["One","Three","All five"],0,"The weights changed. The count stayed at one out of five.");

  lesson(1,"depth","Why one order gets three prices","Market buy size",[1,30,1],shares,depth,[
    [6,"Meet the sellers","Each square is a share. The cheapest ten are offered at ₹100. A market buy takes those first."],
    [16,"Run out of cheap shares","Slide beyond ten. The next six shares cost ₹101 each in this frozen order book."],
    [25,"Compare the average","The last five fill at ₹103. A buy limit at ₹100 would leave the rest waiting in this example."]
  ],"How many shares can fill immediately at ₹100 or less?",["30","20","10"],2,"Only ten shares are offered at ₹100. Higher offers exceed the limit.");

  lesson(2,"average","Smooth out a noisy chart","Days in the average",[2,10,1],n=>n+" days",average,[
    [2,"Trace the black line","Each bend is a closing price. Purple averages the most recent closes."],
    [5,"Stretch the window","Move from two days to five. A single jump now has less influence on the purple line."],
    [10,"Notice the delay","A longer window carries more old prices. The average takes longer to follow a reversal."]
  ],"Which line reacts faster to one big move?",["2-day average","10-day average"],0,"One close contributes half of a two-day average and a tenth of a ten-day average.");

  lesson(3,"profit","Where did the revenue go?","Costs per ₹100 of sales",[10,100,5],money,cost=>[
    ring(100-cost,cost,"Profit","Costs"), `${money(100-cost)} remains from ₹100 of sales. That is a ${percent(100-cost)} profit margin.`
  ],[[60,"Start with sales","A shop sells a bag for ₹100. All its expenses together cost ₹60."],
     [80,"Pay the bills","Raise the cost of making and selling that bag. Sales stay the same."],
     [95,"Find the cushion","A thin margin leaves little room for a rise in costs. Compare the green slices at ₹60 and ₹95."]],
  "Costs reach ₹80 on sales of ₹100. What is the margin?",["80%","20%"],1,"Profit is ₹20. Divide it by ₹100 of sales.");

  lesson(3,"pe","When a cheaper share costs more","Earnings per share",[2,20,1],money,eps=>[
    bars([["Share A · ₹100",100/eps,plum],["Share B · ₹200",20,mint]],v=>Number(v.toFixed(1))+"×"),
    `A costs ${Number((100/eps).toFixed(1))} times its annual earnings. B earns ₹10 per share and trades at 20×.`
  ],[[10,"Compare like with like","Price divided by annual earnings per share gives the P/E multiple."],
     [5,"Make the multiples equal","A costs half as much as B. With half the earnings, both trade at the same multiple."],
     [2,"Shrink earnings","The price stays at ₹100. A higher multiple can reflect growth expectations or temporarily low earnings."]],
  "A costs ₹100 and earns ₹2 per share. Its P/E is…",["2×","20×","50×"],2,"₹100 divided by ₹2 gives 50 times earnings.");

  lesson(4,"leverage","A small move on a big contract","Price move",[-10,10,1],percent,n=>[
    bars([["Underlying move",n,plum],["P&L ÷ initial margin",n*5]],percent),
    `On ₹10,000 exposure, the result is ${money(n*100)} against ₹2,000 initial margin. Costs excluded.`
  ],[[2,"Control a larger amount","This fictional futures position has exposure five times its initial margin."],
     [-4,"Reverse direction","Move left. A 4% drop costs ₹400, a fifth of the starting margin."],
     [-10,"Measure both ways","Leverage magnifies gains and losses. A margin deposit does not cap possible losses."]],
  "What does a 5% fall cost this long position?",["₹500","₹100"],0,"The price move acts on the full ₹10,000 exposure.");

  lesson(4,"hedge","Offset a falling portfolio","Share of exposure hedged",[0,100,10],percent,n=>[
    bars([["Basket loss",-1000],["Short futures gain",10*n],["Combined",10*n-1000]]),
    `Net change ${money(10*n-1000)} if both move together and costs are zero.`
  ],[[0,"Set the shock","A ₹10,000 basket falls 10%. Start with no offset."],
     [50,"Add the opposite move","A short futures position gains as the underlying falls. At half coverage it offsets half the loss."],
     [100,"Look for the trade-off","An exact hedge also offsets gains. Real baskets can move differently from the futures contract."]],
  "At 50% coverage, what is the combined change?",["₹0","−₹500","−₹1,000"],1,"The ₹500 hedge gain offsets half the ₹1,000 loss.");

  function payoff(price,fn) {
    return [graph(sequence(80,130,fn),price-80,"₹80 at expiry","₹130 at expiry"),
      `At ${money(price)}, profit or loss per unit is ${money(fn(price))} after premiums, before charges.`];
  }
  lesson(5,"call","When does a call break even?","Price at expiry",[80,130,1],money,p=>payoff(p,x=>Math.max(0,x-100)-5),[
    [90,"Pay for a right","A call gives its buyer the right to buy at ₹100. Here that right costs ₹5 per unit."],
    [103,"Recover the premium","At ₹103 the right is worth ₹3. Subtract the ₹5 paid and the net result is still negative."],
    [115,"Cross the zero line","At expiry, each rupee above ₹105 adds a rupee of net profit per unit."]],
  "Which expiry price gives zero net profit?",["₹95","₹100","₹105"],2,"At ₹105 the ₹5 payoff exactly covers the premium.");
  lesson(5,"put","What a put protects","Price at expiry",[80,130,1],money,p=>payoff(p,x=>Math.max(0,100-x)-4),[
    [112,"Buy the right to sell","This put gives the right to sell at ₹100. Its premium is ₹4 per unit."],
    [96,"Find the crossing","At ₹96 the right is worth ₹4 at expiry, covering the premium."],
    [84,"Slide downhill","Below ₹96 the put buyer’s net profit rises as the underlying falls."]],
  "At ₹112, what does this put buyer lose per unit?",["₹4","₹12","₹16"],0,"The put expires without value. The premium was ₹4.");

  lesson(6,"spread","Build a capped payoff","Price at expiry",[80,130,1],money,p=>payoff(p,x=>Math.max(0,x-100)-Math.max(0,x-110)-3),[
    [90,"Pair two calls","Buy a ₹100 call and sell a ₹110 call with the same expiry. Together they cost ₹3 net."],
    [106,"Enter the rising section","Between the strikes, the bought call gains value while the sold call has no expiry value."],
    [125,"Hit the ceiling","Above ₹110 the two slopes cancel. The strike gap less the premium is the maximum net gain."]],
  "What is the maximum profit per unit at expiry?",["₹10","₹7","₹3"],1,"The ₹10 strike gap minus ₹3 paid leaves ₹7.");
  lesson(6,"straddle","Why direction can matter less","Price at expiry",[80,130,1],money,p=>payoff(p,x=>Math.abs(x-100)-8),[
    [100,"Combine two rights","Buy a call and a put at ₹100 with the same expiry. The two premiums total ₹8."],
    [108,"Find one edge","At ₹108 the call recovers the entire cost. The put expires without value."],
    [92,"Find its mirror","At ₹92 the put covers the cost. Between these two prices the position loses money at expiry."]],
  "Which pair breaks even at expiry?",["₹92 and ₹108","₹96 and ₹104"],0,"The price must move ₹8 away from the strike in either direction.");

  lesson(7,"ledger","Selling price versus gain","Sale proceeds",[600,1600,50],money,sale=>[
    bars([["Sale proceeds",sale,plum],["Purchase cost",1000,gold],["Gain or loss",sale-1000]]),
    `Sale less purchase price gives ${money(sale-1000)} before charges and tax.`
  ],[[1400,"Keep the purchase record","A holding cost ₹1,000. The sale amount includes the money originally invested."],
     [1000,"Find zero gain","Move the sale proceeds to ₹1,000. Money returns, but the price gain is zero."],
     [750,"Record a loss","A sale below cost creates a loss here. Tax treatment depends on the instrument and classification."]],
  "A ₹1,400 sale on a ₹1,000 purchase gives what gain before costs?",["₹1,400","₹400"],1,"Subtract the acquisition cost first.");
  lesson(7,"tax","How a tax rate changes a gain","Illustrative flat rate",[0,40,1],percent,rate=>[
    ring(5000-rate*50,rate*50,"Retained","Tax"),
    `A fictional ${percent(rate)} rate on ₹5,000 leaves ${money(5000-rate*50)}. Actual rules vary.`
  ],[[0,"Start with a taxable amount","Assume ₹5,000 is already classified as taxable. This exercise uses invented rates."],
     [10,"Take a percentage","At 10%, one tenth goes to tax. Watch how the retained amount changes."],
     [20,"Compare two cases","The actual calculation can involve exemptions, holding periods and other income. This model isolates one rate."]],
  "With a hypothetical 20% flat rate, how much of ₹5,000 remains?",["₹1,000","₹5,000","₹4,000"],2,"₹1,000 goes to tax and ₹4,000 remains.");

  lesson(8,"oil","Oil is flat. Why does it cost more?","Rupees per US dollar",[65,110,1],money,rate=>[
    bars([["At ₹80 per dollar",6400,plum],["At the selected rate",rate*80,gold]]),
    `At $80 a barrel, the rupee cost changes by ${money(80*(rate-80))} from the base case.`
  ],[[80,"Price one barrel","Hold crude at $80. At ₹80 per dollar that costs ₹6,400 before other costs."],
     [90,"Change the currency","One dollar now needs more rupees. The oil price in dollars stays fixed."],
     [75,"Reverse the move","A stronger rupee lowers this import cost. Retail fuel prices also include taxes and other costs."]],
  "At ₹90 per dollar, what does an $80 barrel cost?",["₹7,200","₹6,400"],0,"Multiply the dollar price by the rupees needed for one dollar.");
  lesson(8,"bond","Why bond prices move against yields","Required annual yield",[0,15,1],percent,rate=>[
    graph(sequence(0,15,r=>1000/(1+r/100)-1000),rate,"0% yield","15% yield"),
    `Price now ${money(1000/(1+rate/100))}. The curve shows the discount from the ₹1,000 repayment.`
  ],[[0,"Fix the repayment","A zero-coupon bond promises ₹1,000 in one year. Assume the issuer pays in full."],
     [5,"Discount the future","At a required return of 5%, the current price times 1.05 must equal ₹1,000."],
     [12,"Ask for a higher yield","The repayment is fixed. A buyer who wants a higher return must pay less today."]],
  "If the required yield rises, this bond’s price…",["Rises","Falls"],1,"A smaller purchase price produces a larger return on the same repayment.");

  lesson(9,"drawdown","Why a 50% recovery falls short","Loss from the peak",[0,80,5],percent,n=>[
    bars([["Loss from ₹100",-n],["Gain needed to recover",100*n/(100-n)]],percent),
    `After falling to ${money(100-n)}, the remaining balance must grow by ${percent(100*n/(100-n))} to reach ₹100.`
  ],[[10,"Lose a tenth","₹100 becomes ₹90. The ₹10 needed to recover is now measured against ₹90."],
     [50,"Halve the balance","The same ₹50 is half the original amount and all of the remaining amount."],
     [75,"Change the base","The deeper the drop, the steeper the percentage climb back."]],
  "After a 50% fall, what rise restores the original value?",["50%","75%","100%"],2,"₹50 must double to reach ₹100.");
  lesson(9,"mix","What concentration changes","Weight in company A",[0,100,5],percent,w=>[
    bars([["Company A",-30],["Company B",10],["Portfolio",10-.4*w]],percent),
    `A falls 30% and B rises 10%. The weighted result is ${percent(10-.4*w)}.`
  ],[[100,"Hold one company","With all the money in A, the portfolio absorbs its whole fall."],
     [50,"Split the money","Equal weights halve both contributions. The total is halfway between their returns."],
     [25,"Find the balance","One particular mix cancels this one shock. Other shocks would give different results."]],
  "At equal weights the portfolio return is…",["−10%","−20%"],0,"Half of −30% plus half of 10% gives −10%.");

  lesson(10,"expectancy","Can a winning system lose?","Winning trades out of 10",[0,10,1],count,w=>[
    bars([["Total wins",w*50],["Total losses",-(10-w)*100],["Net result",150*w-1000]]),
    `Ten trades bring ${money(150*w-1000)} before fees, or ${money(15*w-100)} on average per trade.`
  ],[[5,"Give wins and losses sizes","Each winning trade gains ₹50. Each losing trade costs ₹100."],
     [6,"Win most trades","Six wins bring in ₹300, but four losses cost ₹400. Check the net bar."],
     [7,"Find the turning point","Seven wins cover three losses here. A small sample can differ sharply from future results."]],
  "With six wins out of ten, what is the total?",["₹100","−₹100","₹300"],1,"Six gains of ₹50 less four losses of ₹100 is −₹100.");
  lesson(10,"cost","The hidden cost of repetition","Round trips",[1,100,1],count,n=>[
    bars([["Gross gain",500,plum],["Total friction",-n*8],["After costs",500-n*8]]),
    `With ₹8 in fees and slippage per round trip, ${n} trades leave ${money(500-n*8)}.`
  ],[[5,"Start with a backtest","Assume the same ₹500 gross result for several versions of a system."],
     [40,"Add friction","Each buy and sell pair consumes ₹8 in total. This includes an allowance for execution prices."],
     [80,"Compare with gross profit","Gross performance can look positive while repeated trading produces a net loss."]],
  "Which cost belongs in a realistic backtest?",["Only profitable trades","Only the final trade","Fees and slippage on each trade"],2,"Every execution can affect the net result.");

  lesson(11,"growth","When returns earn returns","Time invested",[1,35,1],years,n=>{
    const compound = t => 10000*Math.pow(1.08,t);
    return [graph(sequence(0,35,compound),n,"Today","35 years",money,sequence(0,35,t=>10000+800*t)),
      `Reinvested ${money(compound(n))} · Simple growth ${money(10000+800*n)}. Assumed 8% yearly, before costs.`];
  },[[3,"Start with ₹10,000","Purple adds the same ₹800 each year. Black earns 8% on the growing balance."],
     [15,"Let the gains earn","Move right. Each year the reinvested balance starts a little further ahead."],
     [30,"Compare the gap","The curves assume a constant rate. Actual market returns vary from year to year."]],
  "Which curve earns returns on earlier gains?",["Black","Purple"],0,"The black curve compounds each year’s gains.");
  lesson(11,"sip","What a monthly SIP buys","Second month’s fund price",[20,100,5],money,nav=>{
    const total=20+1000/nav;
    return [bars([["Month 1 · ₹50 per unit",20,plum],["Month 2",1000/nav,mint]],n=>Number(n.toFixed(2))+" units"),
      `₹2,000 buys ${Number(total.toFixed(2))} units in total. Average cost is ${money(2000/total)} per unit.`];
  },[[50,"Invest the same amount","A systematic investment plan puts ₹1,000 into the fund each month. Its price per unit is called NAV."],
     [25,"Halve the price","The same ₹1,000 now buys twice as many units. Count both purchases."],
     [80,"Raise the price","Fewer units fit the same budget. The value of each unit can still rise or fall."]],
  "At a NAV of ₹25, how many units does ₹1,000 buy?",["25","40","50"],1,"Divide ₹1,000 by ₹25 to get 40 units.");

  lesson(12,"anchor","The price you remember","Remembered purchase price",[60,140,5],money,x=>[
    bars([["Your anchor",x,plum],["Today’s quote",100,gold],["Paper gain or loss",100-x]]),
    `Your paper result is ${money(100-x)} per share. The same company still trades at ₹100.`
  ],[[70,"Imagine buying early","A ₹70 purchase makes ₹100 look like a gain. Notice your first reaction."],
     [130,"Switch seats","Now imagine paying ₹130. Would you describe the same ₹100 quote differently?"],
     [100,"Separate memory from value","Your entry changes your own result. Assessing the business still requires evidence about its prospects."]],
  "Which fact changes when only your entry moves?",["The company’s sales","Today’s quote","Your gain or loss"],2,"The purchase price is personal to the holder.");
  lesson(12,"streak","The pull of a streak","Consecutive heads",[1,10,1],count,n=>[
    sequence(1,10,i=>dot(64+78*((i-1)%5),52+66*Math.floor((i-1)/5),i<=n?gold:"#e2e0d8",26)+label(64+78*((i-1)%5),58+66*Math.floor((i-1)/5),i<=n?"H":"·",18)).join("") +
      label(220,196,"Next toss    50% H   /   50% T",18),
    `${n} heads in a row. A fresh toss of this fair coin still has two equally likely outcomes.`
  ],[[2,"Start with a fair coin","Assume independent tosses. Neither side has an advantage."],
     [6,"Expect a reversal?","A run of heads can make tails feel overdue. Each new toss still starts at 50%."],
     [10,"Question the assumption","Markets can have dependencies. A streak alone cannot establish that a reversal is due."]],
  "After ten heads, what is the next fair toss’s chance of tails?",["50%","90%"],0,"The independent coin has no memory of previous tosses.");

  lesson(13,"cash","Profit without cash","Collected this month",[0,100,5],percent,n=>[
    bars([["Accounting profit",3000,plum],["Cash collected",100*n,gold],["Net operating cash",100*n-7000]]),
    `Customers still owe ${money(10000-100*n)}. Cash after paying costs is ${money(100*n-7000)}.`
  ],[[100,"Recognise the sale","A business delivers ₹10,000 of goods and pays ₹7,000 of costs. Assume no other flows."],
     [50,"Let customers pay later","Only half the invoice arrives this month. The unpaid part is a receivable."],
     [70,"Cover the cash bills","At 70% collection, cash just covers costs even though profit is ₹3,000."]],
  "If customers pay ₹5,000 now, what is net cash?",["₹3,000","−₹2,000"],1,"₹5,000 collected less ₹7,000 paid leaves a ₹2,000 shortfall.");
  lesson(13,"model","Build an operating forecast","Units sold",[0,200,5],units,n=>[
    graph(sequence(0,200,x=>40*x-4000),n,"0 units","200 units"),
    `Sales ${money(100*n)} · Variable costs ${money(60*n)} · Fixed costs ₹4,000 · Result ${money(40*n-4000)}.`
  ],[[40,"Set the assumptions","Each unit sells for ₹100 and costs ₹60 to make. Rent stays at ₹4,000."],
     [100,"Cross the break-even point","Each sale contributes ₹40 towards rent. Find where the line crosses zero."],
     [155,"Stress the forecast","Move the volume down again. Fixed costs stay put even when demand falls."]],
  "How many units cover rent?",["40","60","100"],2,"₹4,000 divided by ₹40 contribution per unit gives 100.");

  lesson(14,"deductible","Who pays a hospital bill?","Eligible bill",[1000,50000,1000],money,bill=>[
    ring(Math.min(10000,bill),Math.max(0,bill-10000),"You","Insurer"),
    `With a ₹10,000 deductible, the insurer covers ${money(Math.max(0,bill-10000))} in this simplified policy.`
  ],[[5000,"Begin below the threshold","A deductible is the eligible amount you cover before this policy starts paying."],
     [16000,"Cross the threshold","The first ₹10,000 stays with you. The insurer covers the next ₹6,000."],
     [40000,"Compare larger bills","This example assumes a single eligible claim and no other limits or exclusions."]],
  "On a ₹40,000 eligible bill, the insurer pays…",["₹30,000","₹40,000","₹10,000"],0,"The first ₹10,000 is the deductible.");
  lesson(14,"copay","A percentage of every claim","Co-payment rate",[0,50,5],percent,n=>[
    ring(500*n,50000-500*n,"You","Insurer"),
    `For an eligible ₹50,000 bill, you pay ${money(n*500)} and the insurer pays ${money(50000-n*500)}.`
  ],[[0,"Fix the bill","Assume ₹50,000 is eligible, with no deductible and enough cover."],
     [10,"Share the expense","A 10% co-payment assigns one tenth of the eligible claim to you."],
     [25,"Change your share","This portion scales with the bill. Compare it with the fixed deductible in the previous lesson."]],
  "At a 10% co-pay on ₹50,000, what is your share?",["₹500","₹5,000","₹45,000"],1,"One tenth of ₹50,000 is ₹5,000.");

  lesson(15,"bank","How a bank earns a spread","Average funding rate",[2,10,1],percent,n=>[
    bars([["Loan interest",800,plum],["Interest paid",100*n,gold],["Difference",800-100*n]]),
    `The rate spread is ${8-n} percentage points on equal ₹10,000 balances. The interest difference is ${money(800-100*n)}.`
  ],[[3,"Follow the interest","A simplified bank lends ₹10,000 at 8% for one year. Its funding also costs interest."],
     [6,"Make funding dearer","The loan rate stays fixed. As funding costs rise the spread narrows."],
     [9,"Test a squeeze","The difference can turn negative. Actual bank profits also depend on defaults, expenses and fees."]],
  "Funding rises and lending rates stay fixed. The spread…",["Widens","Stays flat","Narrows"],2,"The gap between interest earned and interest paid shrinks.");
  lesson(15,"airline","How full must the plane be?","Seats sold",[0,100,1],count,n=>[
    sequence(0,99,i=>rect(34+(i%20)*19,22+Math.floor(i/20)*34+(i>=40?12:0),14,23,i<n?mint:"#d9dad6",4)).join("")+
    label(220,222,`${n} of 100 seats · ${n}% load factor`,17),
    `At ₹3,000 a seat and ₹2,10,000 fixed flight cost, the result is ${money(3000*n-210000)}.`
  ],[[45,"Board the passengers","The load factor is the share of available seats sold. Here the average fare is fixed."],
     [70,"Cover the flight cost","Add passengers until revenue matches the cost. Assume all seats fly the same distance."],
     [95,"Look past occupancy","Seat sales alone leave out changing fares, fuel and other costs. This model fixes them."]],
  "At this fare, how many seats cover the flight cost?",["70","80","100"],0,"70 seats at ₹3,000 bring in ₹2,10,000.");

  lesson(16,"social","Follow a social project","Funding received",[0,100000,5000],money,n=>[
    ring(n,100000-n,"Raised","Gap"),`${percent(n/1000)} of a ₹1 lakh project is funded. The gap is ${money(100000-n)}.`
  ],[[25000,"Set a social goal","An eligible nonprofit seeks ₹1 lakh for a project through a social stock exchange."],
     [65000,"Track the funding","In this example it issues zero-coupon zero-principal instruments. Holders receive no interest or principal repayment."],
     [100000,"Distinguish money from impact","Full funding measures money raised. Check the project’s outcomes separately."]],
  "What principal repayment does this instrument promise?",["The amount raised","None"],1,"Zero principal means there is no principal repayment.");
  lesson(16,"impact","Did the programme work?","Learners passing the assessment",[0,100,5],count,n=>[
    bars([["Enrolled",100,plum],["Passed",n,mint],["Target",75,gold]],count),
    `${n} of 100 passed. That is ${Math.abs(75-n)} ${n>=75?"at or above":"below"} the target of 75.`
  ],[[30,"Count activity","A funded programme enrols 100 learners. Enrolment records an activity."],
     [75,"Check an outcome","The project chose a target of 75 learners passing an assessment."],
     [90,"Ask what changed","An outcome is more informative with a baseline and a comparison group. A pass rate alone cannot prove cause."]],
  "Which measure records the learning outcome here?",["Money raised","Enrolments","Assessment passes"],2,"The assessment measures the stated skill, while enrolment tracks participation.");

  lesson(17,"pension","Inside a retirement account","Equity allocation",[0,70,5],percent,n=>[
    ring(100*n,10000-100*n,"Equity","Debt"),
    `A hypothetical ₹10,000 NPS contribution puts ${money(100*n)} into equity and ${money(10000-100*n)} into debt.`
  ],[[20,"Split a contribution","This two-asset illustration simplifies the choices in a National Pension System account."],
     [45,"Move the allocation","Increasing one share reduces the other. Both equity and debt can change in market value."],
     [65,"Separate mix from return","An allocation states where the money goes. Actual scheme rules, choices and performance vary."]],
  "At 45% equity, what amount goes to debt?",["₹5,500","₹4,500"],0,"Debt receives the remaining 55% of ₹10,000.");
  lesson(17,"annuity","From a pot to an income","Example annual payout rate",[3,9,0.5],percent,r=>[
    bars([["Monthly at 4%",2000,plum],["Selected monthly payout",600000*r/1200,mint]]),
    `On ₹6 lakh converted to an annuity, the illustrated monthly payment is ${money(600000*r/1200)}.`
  ],[[4,"Choose an example pot","Suppose ₹6 lakh of retirement savings buys an annuity. We model a level payment."],
     [6,"Turn a year into months","Multiply the pot by this fictional annual payout rate and divide by twelve."],
     [8,"Compare the terms","The actual quote depends on age and contract features, including survivor payments and return of purchase price."]],
  "At a hypothetical 6% annual payout, what arrives monthly?",["₹36,000","₹3,000"],1,"Six percent gives ₹36,000 a year. Divide by twelve.");

  // An independent hands-on checkpoint for each diagram, before the final question.
  const challenges = {
    candle: ["Stop on the first trade that reaches ₹112.",10],
    index: ["Give the winner half of the index.",50],
    depth: ["Buy just enough to use the first ₹103 share.",21],
    average: ["Use the last trading week of five closes.",5],
    profit: ["Leave ₹35 of profit from ₹100 of sales.",65],
    pe: ["Set A’s multiple to 10×.",10],
    leverage: ["Find the price change that loses ₹300.",-3],
    hedge: ["Leave ₹200 of the loss uncovered.",80],
    call: ["Find a net profit of ₹5 per unit.",110],
    put: ["Find a net profit of ₹6 per unit.",90],
    spread: ["Find the lowest expiry price at the profit ceiling.",110],
    straddle: ["On the rising side, make a profit of ₹4 per unit.",112],
    ledger: ["Find the sale that produces a ₹150 loss.",850],
    tax: ["Keep ₹4,250 after this imaginary tax.",15],
    oil: ["Find the exchange rate that makes a barrel cost ₹6,800.",85],
    bond: ["Find the whole-number yield that prices the bond closest to ₹909.",10],
    drawdown: ["Find the loss that needs a 25% recovery.",20],
    mix: ["Find the mix that leaves the portfolio flat.",25],
    expectancy: ["Find the fewest wins needed for a positive result.",7],
    cost: ["Leave exactly ₹100 after costs.",50],
    growth: ["Find the first whole year when the black curve doubles your ₹10,000.",10],
    sip: ["Buy 20 units in month two.",50],
    anchor: ["Find the entry that leaves a ₹15 paper loss.",115],
    streak: ["Build a run of eight heads. Did the next toss change?",8],
    cash: ["End the month with ₹1,000 of net operating cash.",80],
    model: ["Find the sales volume that leaves ₹2,000 after costs.",150],
    deductible: ["Make the insurer pay ₹8,000.",18000],
    copay: ["Set your share of the bill to ₹7,500.",15],
    bank: ["Leave a spread of three percentage points.",5],
    airline: ["Fill enough seats to make ₹30,000.",80],
    social: ["Leave a funding gap of ₹25,000.",75000],
    impact: ["Beat the target by ten learners.",85],
    pension: ["Allocate ₹3,000 to debt.",70],
    annuity: ["Find the annual rate that pays ₹2,500 each month.",5]
  };

  const quickLabs = lessons.slice();
  const course = window.buildMarketCourse(quickLabs,challenges,{
    money, percent, rect, line, label, path, dot, mint, coral, plum, gold, ink
  });
  lessons.push(...course);
  const byId = new Map(lessons.map(item=>[item.id,item]));
  const progressKey = "moneylens.school.v1";
  function readProgress() {
    try {
      const saved = JSON.parse(localStorage.getItem(progressKey));
      if (saved && Array.isArray(saved.passed)) return {
        passed: [...new Set(saved.passed.filter(id=>byId.has(id)))],
        id:saved.id, step:saved.step
      };
    } catch { /* Storage may be disabled. */ }
    return {passed:[]};
  }
  const progress = readProgress();
  const complete = new Set(progress.passed);
  function isComplete(item) {
    return complete.has(item.id) || (item.labId && complete.has(item.labId));
  }
  function chapterCount() {
    return course.filter(isComplete).length;
  }
  const stepNames = ["Observe", "Experiment", "Your turn", "Check"];
  function currentLesson() {
    return byId.get(progress.id) || course[0];
  }

  function invitation() {
    const lesson = currentLesson();
    return `<button class="school-invite" data-tab="learn" aria-label="Market School">
      <span><small>MARKET SCHOOL · ${chapterCount()} / ${course.length} CHAPTERS</small>
      <strong>${lesson.title}</strong><b>${progress.id ? "Continue learning" : "Try the first lesson"} <span aria-hidden="true">→</span></b></span>
      <svg viewBox="0 0 240 132" aria-hidden="true">
        ${[3,6,9].map(i=>line(0,i*12,240,i*12,"#d9d5c9","3 4")).join("")}
        ${[42,64,51,82,74,97,68,89].map((n,i,series)=>{
          const x = 12+i*30, y = 120-n, prev = 120-(series[i-1]||23);
          return line(x,Math.min(y,prev)-12,x,Math.max(y,prev)+13) + rect(x-8,Math.min(y,prev),16,Math.abs(prev-y),colour(prev-y),3);
        }).join("")}
      </svg></button>`;
  }

  function show(root,app) {
    let lesson = currentLesson();
    let step = progress.step || 0;
    const route = location.hash.match(/^#learn\/([a-z0-9]+)\/([1-4])$/);
    const linked = route && byId.get(route[1]);
    if (linked) {
      lesson = linked;
      step = Number(route[2])-1;
    }
    if (!Number.isInteger(step) || step < 0 || step > 3) step = 0;
    let timer;
    let storageAvailable = true;
    const find = selector => root.querySelector(selector);
    function save() {
      progress.id = lesson.id;
      progress.step = step;
      try { localStorage.setItem(progressKey, JSON.stringify(progress)); }
      catch { storageAvailable = false; }
    }
    function stop() {
      clearInterval(timer);
      timer = undefined;
      const play = find("[data-play]");
      if (play) play.textContent = "▶ Play";
    }

    function draw() {
      const input = find("[data-dial]");
      const value = input.valueAsNumber;
      const [diagram,caption] = lesson.visual(value);
      find("[data-picture]").innerHTML = diagram;
      find("[data-observation]").textContent = caption;
      find("[data-reading]").textContent = lesson.format(value);
      input.setAttribute("aria-valuetext",lesson.format(value));
      const hint = find("[data-hint]");
      if (hint) {
        const target = challenges[lesson.id][1];
        const solved = lesson.solved ? lesson.solved(value) : value===target;
        hint.textContent = solved ? "✓ You found it" : value<target ? "Move right →" : "← Move left";
        hint.classList.toggle("solved",solved);
      }
    }

    function play() {
      if (timer) return stop();
      const dial = find("[data-dial]");
      const [min,max,increment] = lesson.range;
      if (dial.valueAsNumber >= max) dial.value = min;
      find("[data-play]").textContent = "Ⅱ Pause";
      draw();
      const ticks = (max-min)/increment;
      timer = setInterval(()=>{
        if (!dial.isConnected) return stop();
        dial.stepUp();
        draw();
        if (dial.valueAsNumber >= max) stop();
      },Math.max(35,Math.round(4200/ticks)));
    }

    function catalog() {
      const dialog = find("dialog");
      const search = dialog.querySelector("input");
      const list = dialog.querySelector("[data-list]");
      const modulePicker = dialog.querySelector("select");
      const unfinished = dialog.querySelector('[type="checkbox"]');
      const groups = modules.map(([topic],i)=>({
        key:String(i+1), name:topic, items:course.filter(item=>item.module===i+1)
      }));
      groups.push({key:"labs",name:"Quick labs",items:quickLabs});
      function filter() {
        const term = search.value.trim().toLowerCase();
        const selected = modulePicker.value;
        list.innerHTML = groups.map(({key,name,items})=>{
          if (selected && key!==selected) return "";
          const matches = items.filter(item=>{
            if (unfinished.checked && isComplete(item)) return false;
            if (!term) return true;
            const number = item.chapter ? `${item.module}.${item.chapter}` : "";
            if (/^\d+\.\d+$/.test(term)) return term === number;
            return [name,item.title,item.control,item.theme,...item.steps.flat()].join(" ").toLowerCase().includes(term);
          });
          if (!matches.length) return "";
          const expanded = selected || term || matches.includes(lesson);
          const count = items.filter(isComplete).length;
          return `<details ${expanded?"open":""}><summary>
            <span>${key==="labs"?"":key+". "}${name}</span>
            <span>${term || unfinished.checked ? matches.length+" found" : count+" / "+items.length}</span>
          </summary>
          <section>${matches.map(item=>`<button data-open="${item.id}" ${item===lesson?'aria-current="true"':""}>
            <span class="chapter-id">${item.chapter || "Lab"}</span>
            <b>${item.title}</b><span>${isComplete(item)?"✓ Done":"→"}</span>
          </button>`).join("")}</section></details>`;
        }).join("") || "<p>No matches. Change the module or search terms.</p>";
        list.scrollTop = 0;
      }
      modulePicker.onchange = unfinished.onchange = filter;
      search.oninput = filter;
      list.onclick = event=>{
        const button = event.target.closest("[data-open]");
        if (!button) return;
        dialog.close();
        lesson = byId.get(button.dataset.open);
        step = 0;
        renderStep();
      };
      filter();
      dialog.showModal();
      list.querySelector('[aria-current]')?.scrollIntoView({block:"nearest"});
    }

    function renderStep(scroll=true) {
      stop();
      save();
      const track = lesson.chapter ? course : quickLabs;
      const index = track.indexOf(lesson);
      const finished = track.filter(isComplete).length;
      const [name,slug] = modules[lesson.module-1];
      const [min,max,increment] = lesson.range;
      const quiz = step === 3;
      const [initial,title,text] = lesson.steps[Math.min(step,2)];
      const next = track[(index+1)%track.length];
      const passed = isComplete(lesson);
      const source = lesson.chapter ? "chapter/"+lesson.slug : "module/"+slug;
      const address = `#learn/${lesson.id}/${step+1}`;
      if (location.hash !== address) {
        try { history.replaceState(null,"",address); }
        catch { /* WebKit can rate-limit rapid lesson changes. Keep the lesson usable. */ }
      }
      root.innerHTML = `<div class="school">
        <header class="school-head"><button class="secondary" data-library>☰ &nbsp; All lessons</button>
          <span data-count>${finished} of ${track.length} complete</span>
          <progress aria-label="Lessons complete" value="${finished}" max="${track.length}"></progress>
        </header>
        <div class="school-layout">
          <section class="studio" aria-label="Interactive example">
            <div class="studio-header"><span>${lesson.chapter ? lesson.module+"."+lesson.chapter+" · " : ""}${name}</span><span>${lesson.theme || "Simulation"}</span></div>
            <h2 tabindex="-1">${lesson.title}</h2>
            <div class="school-plot"><svg role="img" aria-label="${lesson.title}" aria-describedby="readingNote" data-picture viewBox="0 0 440 240" class="${lesson.scrub?"scrubbable":""}"></svg></div>
            <div class="school-controls">
              <label for="schoolDial">${lesson.control}</label><output for="schoolDial" data-reading></output>
              <input id="schoolDial" type="range" data-dial min="${min}" max="${max}" step="${increment}" value="${initial}">
              <button data-play>▶ Play</button><button data-reset aria-label="Reset simulation">↺ Reset</button>
            </div>
            <p id="readingNote" data-observation></p>
            ${step===2 ? `<div class="school-task"><strong>${challenges[lesson.id][0]}</strong><span data-hint role="status"></span></div>` : ""}
          </section>
          <section class="school-guide" aria-label="Lesson steps">
            <div class="school-steps">${stepNames.map((phase,i)=>`<button data-step="${i}" aria-label="Step ${i+1}, ${phase}" ${step===i?'aria-current="step"':""}>${i+1}</button>`).join("")}</div>
            <div class="school-prompt">
              <small>STEP ${step+1} / 4 &nbsp; · &nbsp; ${stepNames[step]}</small>
              <h3>${quiz ? lesson.question : title}</h3>
              ${quiz ? `<div class="school-choices">${lesson.answers.map((answer,i)=>`<button data-answer="${i}">${answer}</button>`).join("")}</div>
                <p role="status" class="verdict">${passed ? "Completed · "+lesson.why : ""}</p>` : `<p>${text}</p>`}
            </div>
            <div class="school-next"><button data-prev ${!step?"disabled":""}>← Back</button>
              <button data-next ${quiz&&!passed?"disabled":""}>${quiz ? index===track.length-1 ? "All lessons" : "Next lesson" : step===2 ? "Test yourself" : "Next"} →</button></div>
            <a href="https://zerodha.com/varsity/${source}/" target="_blank" rel="noopener noreferrer">${lesson.chapter?"Read this chapter":"Explore this topic"} on Varsity ↗</a>
          </section>
        </div>
        <footer><span>${storageAvailable ? "Progress saved on this device" : "Progress is available for this visit only"}</span>
          <button data-charts>Open Market Pulse ↗</button></footer>
        <dialog class="school-library" aria-label="Lesson library">
          <header><h2>All lessons</h2><form method="dialog"><button aria-label="Close lessons">×</button></form></header>
          <input type="search" placeholder="Search 858 chapters and 34 quick labs" aria-label="Search lessons">
          <div class="course-filter"><select aria-label="Module"><option value="">All 17 modules</option>
            ${modules.map(([topic],i)=>`<option value="${i+1}">${i+1}. ${topic}</option>`).join("")}
            <option value="labs">Quick labs</option></select>
            <label><input type="checkbox"> Unfinished</label></div>
          <div data-list></div>
        </dialog>
      </div>`;
      find("[data-play]").onclick = play;
      find("[data-dial]").oninput = ()=>{stop();draw();};
      if (lesson.scrub) {
        const plot = find("[data-picture]");
        const scrub = event => {
          const point = new DOMPoint(event.clientX,event.clientY).matrixTransform(plot.getScreenCTM().inverse());
          const fraction = Math.max(0,Math.min(1,(point.x-39)/362));
          find("[data-dial]").value = Math.round(min+(max-min)*fraction);
          draw();
        };
        plot.onpointerdown = event => {
          stop();
          plot.setPointerCapture(event.pointerId);
          scrub(event);
        };
        plot.onpointermove = event => {
          if (plot.hasPointerCapture(event.pointerId)) scrub(event);
        };
      }
      find("[data-picture]").onclick = event=>{
        const branch = event.target.closest("[data-branch]");
        if (branch) {
          stop();
          find("[data-dial]").value = branch.dataset.branch;
          draw();
        }
      };
      find("[data-reset]").onclick = ()=>{
        stop();
        find("[data-dial]").value = initial;
        draw();
      };
      find("[data-library]").onclick = ()=>{stop();catalog();};
      find("[data-charts]").onclick = ()=>app.navigate("market");
      find("[data-prev]").onclick = ()=>{step--;renderStep();};
      find("[data-next]").onclick = ()=>{
        if (quiz && index===track.length-1) return catalog();
        if (quiz) { lesson=next; step=0; }
        else step++;
        renderStep();
      };
      root.querySelectorAll("[data-step]").forEach(button=>button.onclick=()=>{
        step = Number(button.dataset.step);
        renderStep();
      });
      root.querySelectorAll("[data-answer]").forEach(button=>button.onclick=()=>{
        const correct = Number(button.dataset.answer) === lesson.correct;
        button.dataset.result = correct ? "right" : "wrong";
        find(".verdict").textContent = correct ? "Correct. "+lesson.why : "Try again. "+lesson.why;
        if (!correct) return;
        complete.add(lesson.id);
        if (lesson.labId) complete.add(lesson.labId);
        progress.passed = [...complete];
        save();
        const count = track.filter(isComplete).length;
        find("[data-count]").textContent = `${count} of ${track.length} complete`;
        find("progress").value = count;
        find("[data-next]").disabled = false;
        root.querySelectorAll("[data-answer]").forEach(answer=>answer.disabled=true);
      });
      draw();
      if (scroll) {
        find(".studio h2").focus({preventScroll:true});
        if (window.innerWidth < 1031) find(".school").scrollIntoView({block:"start"});
        else window.scrollTo(0,0);
      }
    }
    renderStep(false);
  }
  window.MoneyLensSchool = {show,invitation};
})();
