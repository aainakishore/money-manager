/* Each row corresponds to a chapter in the same position in chapters.js.
   Numbers are illustrative. No model depends on a quote, account or current tax rate. */
window.buildMarketCourse = function (labs, challenges, tools) {
  const {money, percent, rect, line, label, path, dot, mint, coral, plum, gold, ink} = tools;
  const number = x => Number(x.toFixed(3)).toLocaleString("en-IN",{maximumFractionDigits:3});
  const formats = { "₹":money, "%":percent, "#":number, "×":x=>number(x)+"×" };
  const format = unit => formats[unit] || (x=>number(x)+" "+unit);
  const rows = [];
  let module;
  function start(n) {
    module = [];
    rows[n-1] = module;
  }
  function lab(id) {
    const original = labs.find(item=>item.id===id);
    if (!original) throw Error("Unknown lab "+id);
    module.push({...original, task:challenges[id]});
  }
  function uniqueAnswers(correct, alternatives) {
    const choices = [...new Set([correct,...alternatives])].slice(0,3);
    const offset = (module.length+rows.length)%choices.length;
    return [choices.slice(-offset).concat(choices.slice(0,-offset)),offset];
  }

  function model(input,min,max,unit,output,outUnit,calculate,idea,illustrate) {
    const read = format(unit), show = format(outUnit);
    const at = fraction => Math.round(min+(max-min)*fraction);
    const points = Array.from({length:max-min+1},(_,i)=>calculate(min+i));
    const low = Math.min(...points), high = Math.max(...points);
    const x = v=>39+362*(v-min)/(max-min);
    const y = v=>174-116*(v-low)/(high-low || 1);
    const plot = points.map((v,i)=>[x(i+min),y(v)]);
    const quizInput = at(.7);
    const [answers,correct] = uniqueAnswers(show(calculate(quizInput)),[show(low),show(high),...points.map(show)]);
    const target = at(.45);
    function visual(value) {
      const result = calculate(value);
      const px=x(value), py=y(result);
      const heading = label(20,27,output,16,"start")+label(419,27,show(result),18,"end");
      const chart = heading + (illustrate ? illustrate(value,result) :
        [58,116,174].map(h=>line(39,h,401,h,"#cecac2","3 5")).join("")+
        (low<0&&high>0 ? line(39,y(0),401,y(0),ink,"6 4")+label(26,y(0)+4,"0",12) : "")+
        path(plot,plum,3)+path(plot.slice(0,value-min+1),ink,4)+
        line(39,py,px,py,"#5b6576","3 4")+
        line(px,py,px,184,ink,"3 3")+dot(px,py,result<0?coral:mint,8)+
        label(24,210,read(min),14,"start")+label(416,210,read(max),14,"end")+
        label(220,232,input,14));
      return [chart,`${input} · ${read(value)} → ${output} · ${show(result)}`];
    }
    module.push({control:input, range:[min,max,1],format:read,visual,scrub:!illustrate,
      steps:[[at(.25),output,idea],[at(.8),"Compare the endpoints",`At ${read(min)}, the result is ${show(points[0])}. At ${read(max)}, it is ${show(points.at(-1))}. Trace what happens in between.`],
        [min,"Find a point on the curve",idea]],
      task:[`Move the slider until ${output.toLowerCase()} reaches ${show(calculate(target))}.`,target],
      solved:value=>show(calculate(value))===show(calculate(target)),
      question:`At ${read(quizInput)}, what is the result?`,answers,correct,
      why:`${read(quizInput)} gives ${show(calculate(quizInput))}. ${idea}`});
  }

  function words(text,x,y,limit=18,size=15) {
    const lines = [""];
    for (const word of text.split(" ")) {
      if (lines.at(-1).length+word.length>limit) lines.push("");
      lines[lines.length-1] += (lines.at(-1)?" ":"")+word;
    }
    return lines.map((s,i)=>label(x,y+(i-(lines.length-1)/2)*(size+3),s,size)).join("");
  }

  function sequence(a,b,c,first,second,last) {
    const names=[a,b,c], notes=[first,second,last];
    function visual(i) {
      const stage = names.map((name,k)=>{
        const left=10+k*144;
        return rect(left,72,131,105,i===k?gold:i>k?"#b5ead9":"#e5e2d8",14)+
          dot(left+65,72,i===k?mint:"#fffaf0",16)+label(left+65,77,k+1,15)+words(name,left+65,128,13,14);
      }).join("");
      return [line(75,72,363,72)+stage+line(75,206,363,206,"#83828b","4 5")+dot(75+i*144,206,plum,9),notes[i]];
    }
    const [answers,correct]=uniqueAnswers(b,[a,c]);
    module.push({control:"Stage",range:[0,2,1],format:i=>String(i+1),visual,
      steps:names.map((name,i)=>[i,name,notes[i]]),task:[`Return to “${b}” and check how it connects the two sides.`,1],
      question:`Which step connects “${a}” to “${c}”?`,answers,correct,why:second});
  }

  function option(description,fn) {
    model("Expiry price",70,130,"₹","Net per unit","₹",fn,description+" Prices are per unit at expiry, before charges.");
  }
  const call = (p,k=100)=>Math.max(0,p-k);
  const put = (p,k=100)=>Math.max(0,k-p);

  function tileMap(amount,caption) {
    return Array.from({length:100},(_,i)=>{
      const col=i%20, row=Math.floor(i/20);
      return rect(21+20*col,50+29*row,15,22,i<amount?mint:"#dbd9d2",3);
    }).join("")+label(220,222,caption,15);
  }

  function buyingPower(years,value) {
    const price=10000/value*1000;
    const baskets=10000/price;
    const goods=Array.from({length:10},(_,i)=>{
      const x=24+(i%5)*81, y=53+Math.floor(i/5)*72;
      const active=i<Math.floor(baskets);
      return `<g transform="translate(${x} ${y})" opacity="${active?1:.2}">
        <path d="M16 23 L27 4 M52 23 L41 4" stroke="${ink}" stroke-width="4" stroke-linecap="round"/>
        ${dot(22,23,coral,9)}${dot(44,23,gold,11)}
        <path d="M4 22 H64 L57 54 H11 Z" fill="${mint}" stroke="${ink}" stroke-width="2"/>
        ${[23,34,45].map(dx=>line(dx,31,dx,46)).join("")}</g>`;
    }).join("");
    return goods+label(220,218,`${Math.floor(baskets)} whole baskets · ${money(price)} each`,16);
  }

  function moneyFlow(base,part,caption) {
    const width=360*Math.min(1,part/base);
    return rect(40,83,360,66,plum,8)+rect(40,83,width,66,mint,8)+
      line(40+width,68,40+width,165)+dot(40+width,68,gold)+
      label(40,189,percent(part/base*100),16,"start")+label(400,189,percent(100-part/base*100),16,"end")+
      label(220,222,caption,14);
  }

  start(1);
  model("Years",0,30,"years","Buying power","₹",x=>10000/1.06**x,"₹10,000 buys ten ₹1,000 baskets today. Raise the price by 6% every year. How many whole baskets still fit?",buyingPower);
  sequence("Check identity","Verify registration","Check scope","An impressive logo can be copied.","Look up the intermediary on the regulator’s official register.","Match the exact entity and the service it can offer.");
  sequence("Broker","Exchange","Demat account","Your broker routes a buy order.","An exchange matches compatible orders. Clearing determines the obligations.","After settlement, the shares are recorded in demat through a depository participant.");
  model("New shares",0,100,"shares","Founder stake","%",x=>10000/(100+x),"A founder owns 100 shares. Issuing new shares raises funds and dilutes the founder’s percentage.",x=>moneyFlow(100+x,100,"Founder  /  New investors"));
  model("Listing price",60,145,"₹","Listing gain","₹",x=>10*(x-100),"Ten allotted shares cost ₹100 each. Compare the listing value with the ₹1,000 paid.");
  model("Best offer",100,115,"₹","Bid–ask gap","₹",x=>x-99,"The highest buyer bids ₹99. The difference to the cheapest seller is the spread.");
  lab("index");
  model("Current price",70,130,"₹","Change from close","%",x=>x-100,"The previous close was ₹100. A negative daily move can still follow a rise from the opening price.");
  sequence("Watchlist","Order book","Trade book","A quote is an indication of price.","An order can be waiting, partly filled or cancelled.","The trade book lists executions. Compare the executed quantity with the order.");
  model("Shares matched",0,50,"shares","Cash obligation","₹",x=>x*125,"A ₹125 match creates a cash obligation for the buyer and a share delivery obligation for the seller. Fees are excluded.");
  model("Split factor",1,10,"×","Price per share","₹",x=>600/x,"Split each ₹600 share into equal pieces. With no other change the holding’s total value stays fixed.");
  model("Reported EPS",5,25,"₹","Earnings surprise","%",x=>(x/15-1)*100,"Compare reported earnings per share with a ₹15 expectation. A positive profit can still disappoint.");
  sequence("Set a goal","Choose a horizon","Review risk","Give the goal an amount.","Mark when the money will be needed.","Check how much a fall before that date would matter.");
  sequence("Rights offer","Fresh public issue","Existing holder sale","A rights offer gives eligible holders a chance to subscribe.","A company can raise fresh capital through an FPO.","In an offer for sale the selling shareholder receives the proceeds.");
  lab("depth");

  start(2);
  model("Sessions",1,30,"days","Sample interval","hours",x=>x*6,"Assume six hours per session. A chart summarises only the observations inside the chosen window.");
  model("Latest close",70,130,"₹","Distance from mean","%",x=>(x/95-1)*100,"A ₹95 historical mean is a reference. A gap describes past price behaviour and cannot guarantee a reversal.");
  model("Minutes per bar",1,60,"min","Complete bars","#",x=>Math.floor(360/x),"Group a six-hour price stream into bars. Larger intervals hide more of the path inside each bar.");
  lab("candle");
  function pattern(kind,open,low,high,explanation,prior=[]) {
    const initial=kind==="Doji"?open:high;
    function diagram(close) {
      const candles=[...prior,[open,close,low,high]];
      const y=p=>190-(p-80)*3.8;
      const shape=candles.map(([a,b,l,h],i)=>{
        const x=148+(i-(candles.length-1)/2)*82;
        return line(x,y(l),x,y(h))+rect(x-21,y(Math.max(a,b)),42,Math.max(2,Math.abs(b-a)*3.8),b>=a?mint:coral,3);
      }).join("");
      return [shape+label(280,53,"Open "+money(open),16,"start")+label(280,104,"Close "+money(close),16,"start")+
        label(280,155,"Body "+money(Math.abs(close-open)),16,"start")+label(220,222,kind,16),
        `Upper wick ${money(high-Math.max(open,close))} · Lower wick ${money(Math.min(open,close)-low)}`];
    }
    const [answers,correct]=uniqueAnswers(money(open),[money(open+3),money(open-2)]);
    module.push({control:"Last close",range:[low,high,1],format:money,visual:diagram,
      steps:[[initial,kind,explanation],[low,"Move the last close","Keep the extremes fixed. Watch how the body trades space with each wick."],[high,"Shrink the body","A candle’s body spans its open and close. The shadows show the rest of the range."]],
      task:["Make the final body as thin as possible.",open],question:"Which close makes the last body vanish?",answers,correct,why:"At the opening price, the real body has zero height."});
  }
  pattern("Marubozu",86,86,116,"Open at the low and close at the high. Both wicks disappear in this full-bodied example.");
  pattern("Doji",100,86,114,"The opening and closing prices coincide despite a wide range during the session.");
  pattern("Hammer shape",109,84,115,"A small body near the high leaves a long lower shadow. A hammer interpretation also requires a preceding decline.");
  pattern("Bullish engulfing",90,87,116,"The final green body extends past both ends of the previous red body.",[[110,94,91,113]]);
  pattern("Harami",98,95,105,"The second body fits inside the first one. Compare their opens and closes.",[[114,87,84,117]]);
  pattern("Morning star shape",94,91,114,"A falling body, a small low body and a close back into the first body form this three-session example.",[[116,92,90,119],[87,89,83,90]]);
  model("Latest price",85,115,"₹","Gap to resistance","₹",x=>110-x,"Several previous rallies stalled near ₹110. A negative gap places price above that reference zone.");
  model("Shares traded",0,100,"k","Relative volume","×",x=>x/25,"Average volume is 25 thousand shares. Twice the volume means more activity, with buyers and sellers on both sides.");
  lab("average");
  model("Average gain",0,20,"₹","RSI","#",x=>100*x/(x+5),"Fix the smoothed average loss at ₹5. RSI is 100 times the average gain divided by total average gain and loss.");
  model("Fast EMA",80,120,"₹","MACD line","₹",x=>x-100,"Subtract a slow exponential moving average of ₹100 from the faster average. A crossover changes the sign.");
  model("Retracement",0,100,"%","Price after pullback","₹",x=>150-.5*x,"Measure a pullback from ₹150 after a rise from ₹100. A 50% retracement returns half of that rise.");
  model("Second peak",80,120,"₹","Peak change","₹",x=>x-100,"Compare with a previous high of ₹100. A higher high alone does not establish a sequence of higher lows.");
  model("Current trough",60,100,"₹","Trough change","₹",x=>x-80,"Compare consecutive lows with a prior low of ₹80. Pair this observation with the direction of the peaks.");
  model("Potential gain",0,40,"₹","Reward per risk","×",x=>x/10,"Compare a hypothetical upside with ₹10 downside. The ratio says nothing about how often each outcome occurs.");
  model("Daily high",100,125,"₹","True range","₹",x=>x-92,"Yesterday closed at ₹92 and today’s low is ₹95. True range includes the gap from yesterday’s close.");
  model("Second asset price",40,110,"₹","Indexed value","#",x=>100*x/60,"Rebase an asset that started at ₹60 to 100. Two series can now share a common starting point.");
  model("Closing price",90,120,"₹","Central pivot","₹",x=>(120+90+x)/3,"Use the average of high ₹120, low ₹90 and close. Compare it with the high-low midpoint of ₹105.");

  start(3);
  model("Profit",1,40,"₹","Earnings yield","%",x=>x/2,"Divide annual profit by the ₹200 market value of the entire business. This yield differs from a dividend.");
  model("Years",1,20,"years","Earnings per share","₹",x=>10*1.08**x,"Follow ₹10 of earnings per share growing at an assumed 8%. The market price may follow a different path.");
  sequence("Chair’s message","Audited accounts","Notes","Identify a claim about sales growth.","Compare the claim with reported revenue.","Read the accounting policy and any change in business scope.");
  model("Units sold",0,80,"units","Revenue","₹",x=>x*120,"Sales equal units delivered times ₹120. Costs come later in the statement.");
  lab("profit");
  model("Liabilities",0,100,"₹","Book equity","₹",x=>120-x,"Assets are ₹120. Subtract the claims of creditors to see what is left for owners.",x=>moneyFlow(120,x,"Liabilities  /  Shareholders’ equity"));
  model("Inventory",0,100,"₹","Current assets","₹",x=>50+x,"Add stock to ₹50 of cash and receivables. Inventory may take longer to turn into money.",x=>moneyFlow(50+x,x,"Inventory  /  Cash and receivables"));
  lab("cash");
  model("Net income",0,60,"₹","Return on equity","%",x=>x/2,"Divide annual profit by average book equity of ₹200.");
  model("Borrowing",0,150,"₹","Debt to equity","×",x=>x/50,"A company has ₹50 in equity. Compare debt with this equity base.",x=>moneyFlow(50+x,x,"Debt  /  Equity"));
  lab("pe");
  model("Receivables",0,100,"₹","Collection period","days",x=>365*x/500,"With ₹500 annual credit sales, estimate collection days from average receivables. Longer waits tie up cash.");
  model("Addressable market",10,100,"cr","Implied sales","cr",x=>.08*x,"Test a market-size estimate by assuming an 8% share. Sales cannot be inferred from industry growth alone.");
  model("Discount rate",1,25,"%","Present value","₹",x=>1000/(1+x/100)**5,"Discount one ₹1,000 payment due in five years. More demanding returns lower its present value.");
  model("Value per share",60,160,"₹","Margin of safety","%",x=>100*(x-90)/x,"Compare an uncertain intrinsic value with the ₹90 purchase price. The margin depends on the estimate.");
  model("Growth assumption",0,15,"%","Year five earnings","₹",x=>20*(1+x/100)**5,"Stress a research conclusion by changing just one assumption. Base earnings are ₹20 per share.");

  start(4);
  model("Delivery spot",70,130,"₹","Buyer’s advantage","₹",x=>x-100,"A forward buyer agrees to pay ₹100 later. Compare that commitment with the cash price on delivery day.");
  model("Number of lots",1,20,"lots","Contract value","₹",x=>x*25*120,"Each fictional standard lot represents 25 units at ₹120. A contract multiplier scales the exposure.");
  model("Exit quote",90,110,"₹","Long contract P&L","₹",x=>50*(x-100),"A long position gains when the exit quote exceeds its ₹100 entry. This lot contains 50 units.");
  lab("leverage");
  model("Settlement price",90,110,"₹","Daily settlement","₹",x=>25*(x-101),"Mark a long position of 25 units against yesterday’s ₹101 settlement. The difference is settled in cash.");
  model("Margin assumption",5,40,"%","Illustrative margin","₹",x=>500*x,"Apply a hypothetical percentage to ₹50,000 of exposure. Actual exchange and broker margins vary.");
  model("Offset benefit",0,80,"%","Net margin","₹",x=>12000*(1-x/100),"Reduce a ₹12,000 combined margin by an assumed offset. Removing a hedge may remove the benefit.");
  model("Exit quote",70,130,"₹","Short result","₹",x=>(100-x)*10,"For a short position of ten units, a higher exit price than ₹100 creates a loss.");
  model("Index move",-50,50,"pts","Index future P&L","₹",x=>x*20,"Use a fictional multiplier of 20. A change in index points becomes a rupee result.");
  model("Months to expiry",0,12,"mo","Carry price","₹",x=>100*(1+.06*x/12),"Apply simple annual financing of 6% to a ₹100 spot price, ignoring dividends and frictions.");
  lab("hedge");
  model("New paired contracts",0,60,"lots","Open interest","lots",x=>100+x,"Start with 100 open contracts. A new buyer and new seller together add one contract, not two.");
  model("Delivery quantity",1,50,"units","Delivery value","₹",x=>x*140,"In a physically settled example, delivery of shares worth ₹140 each can involve far more cash than margin.");

  start(5);
  option("A call lets its buyer acquire an asset at ₹100. The premium is ₹3.",p=>call(p)-3);
  model("Option premium",0,15,"₹","Call break-even","₹",x=>100+x,"The strike is ₹100. Add the premium to locate a long call’s expiry break-even before costs.");
  lab("call");
  option("Receive ₹5 for writing a ₹100 call. Above the strike each further rise adds to the writer’s obligation.",p=>5-call(p));
  lab("put");
  option("Receive ₹4 for writing a ₹100 put. The obligation grows when spot falls below the strike.",p=>4-put(p));
  option("Compare a long call and a short put at ₹100 with equal premiums. Their combined result follows the underlying.",p=>call(p)-put(p));
  model("Spot price",70,130,"₹","Call intrinsic value","₹",x=>call(x),"A call is in the money above its ₹100 strike. Intrinsic value excludes time value.");
  model("Spot move",-10,10,"₹","Call value change","₹",x=>.6*x,"With delta held at 0.6, approximate the premium change for a small move in the underlying.");
  model("Spot move",-10,10,"₹","Put value change","₹",x=>-.4*x,"A put with delta −0.4 tends to lose value as spot rises, holding other factors fixed.");
  model("Call units",0,20,"units","Net delta","#",x=>.5*x-4,"Each call contributes 0.5 delta against a fixed −4 delta exposure. Watch the net sign flip.");
  model("Spot move",-10,10,"₹","Updated delta","#",x=>.5+.03*x,"Gamma estimates how fast delta changes. Start with delta 0.5 and hold gamma at 0.03 per rupee.");
  model("Spot move",-10,10,"₹","Convexity term","₹",x=>.5*.04*x*x,"The second-order price adjustment is half gamma times the squared move. Assume gamma 0.04.");
  model("Days elapsed",0,10,"days","Time value","₹",x=>5-.5*x,"Isolate a fictional constant daily decay of ₹0.50. Actual theta changes through time.");
  model("Daily volatility",1,6,"%","Annualised scale","%",x=>x*Math.sqrt(252),"Under independent returns with constant variance, scale daily volatility by the square root of 252.");
  model("Last return",-8,8,"%","Population SD","%",x=>Math.sqrt((6+x*x)/5-(x/5)**2),"Use five daily percentage returns of −2, 1, 1, 0 and the slider value. Average squared deviations, then take the square root.");
  model("Standard deviations",-30,30,"tenths","Relative density","%",x=>100*Math.exp(-.5*(x/10)**2),"A normal curve peaks at its mean. Height here is relative to that peak, not the probability of an exact return.");
  model("Holding period",1,60,"days","Volatility scale","%",x=>20*Math.sqrt(x/252),"Convert an assumed 20% yearly volatility to trading days using square-root scaling.");
  model("Volatility shift",-8,8,"pts","Vega effect","₹",x=>.35*x,"A vega of ₹0.35 per volatility point describes the local sensitivity to implied volatility.");
  model("Spot move",-6,6,"₹","One-day estimate","₹",x=>.5*x+.02*x*x-.4,"Combine delta 0.5, gamma 0.04 and one day of ₹0.40 decay. Hold implied volatility fixed.");
  model("Call delta",0,100,"%","Equivalent units","#",x=>x*.25,"Use a calculator’s delta as a fraction. Multiply it by 25 option units for a local share-equivalent exposure.");
  option("A ₹100 put plus a share bought at ₹100 limits the downside. The premium is ₹4.",p=>p-100+put(p)-4);
  option("A ₹110 call cost ₹6 before a news event. Test whether a rise from ₹100 was large enough to recover its cost.",p=>call(p,110)-6);
  model("Units due",1,100,"units","Strike payment","₹",x=>x*110,"For a physically delivered long call exercised at ₹110, the strike payment is separate from the premium.");
  model("Current premium",0,25,"₹","Unrealised P&L","₹",x=>(x-10)*50,"Revalue 50 long units bought at ₹10 using the current premium. Selling and expiry can produce different results.");

  start(6);
  option("Combine a ₹100 share and a written ₹110 call bringing in ₹2. Examine how the covered call caps gains.",p=>p-100+2-call(p,110));
  lab("spread");
  option("Sell a ₹100 put and buy a ₹90 put for ₹4 net credit. The lower strike limits losses.",p=>4-put(p)+put(p,90));
  option("Sell one ₹100 call and buy two ₹110 calls at zero net premium. Find the valley at the higher strike.",p=>2*call(p,110)-call(p));
  option("Write a ₹90 call and buy calls at ₹100 and ₹110, receiving ₹6 net. Trace all three kinks.",p=>6-call(p,90)+call(p)+call(p,110));
  option("Buying a ₹105 call and selling a ₹105 put replicates a long forward at equal premiums. Compare with delivery at ₹105.",p=>call(p,105)-put(p,105));
  option("Buy a ₹110 put and sell a ₹100 put for ₹6 net debit. Gains flatten below ₹100.",p=>put(p,110)-put(p)-6);
  option("Write a ₹100 call and buy a ₹110 call for ₹3 net credit. The higher strike caps losses.",p=>3-call(p)+call(p,110));
  option("Sell one ₹100 put and buy two ₹90 puts for zero net premium. Trace the result through both strikes.",p=>2*put(p,90)-put(p));
  lab("straddle");
  option("Write both ₹100 options for ₹8 total credit. Losses can extend far beyond this plotted range.",p=>8-Math.abs(p-100));
  option("Buy a ₹95 put and ₹105 call for ₹6 total. The short strangle has the opposite result before costs.",p=>put(p,95)+call(p,105)-6);
  model("Put open interest",0,200,"lots","Put/call ratio","×",x=>x/100,"Fix call open interest at 100 lots. PCR compares outstanding contracts, while max pain considers payout across strikes.");
  option("Buy the ₹85 put and ₹115 call, sell the ₹95 put and ₹105 call, and collect ₹4 total credit. Both wings limit losses.",p=>4+put(p,85)-put(p,95)-call(p,105)+call(p,115));

  start(7);
  sequence("Trade records","Reconcile","Classify","Gather broker statements and contract notes.","Match cash and holdings to the broker ledger.","Group activity before considering any tax treatment.");
  lab("tax");
  sequence("Instrument","Activity facts","Income category","Identify the instrument and delivery terms.","Record intent, frequency and how accounts treat the holding.","Classification depends on the facts and applicable rules.");
  lab("ledger");
  model("Recorded expenses",0,100,"₹","Book profit","₹",x=>80-x,"Start with ₹80 gross trading profit. Subtract recorded expenses. Tax deductibility is a separate question.");
  model("Losing difference",0,100,"₹","Absolute differences","₹",x=>60+x,"Combine a ₹60 gain with the magnitude of a loss. This illustrates one turnover component, not a complete filing calculation.");
  sequence("Income sources","Check eligibility","Reconcile return","List all sources, including other income.","Use the official instructions for the relevant year and taxpayer type.","Match totals against records and reported credits.");
  model("Sale FX rate",65,100,"₹","Rupee gain","₹",x=>110*x-8000,"Buy $100 at ₹80 per dollar and sell for $110. This is a currency illustration. Statutory conversion rules may differ.");

  start(8);
  model("Rupees per dollar",65,100,"₹","Cost of $50","₹",x=>50*x,"In USD/INR, one dollar is the base. Multiply the quote by the number of dollars.");
  model("Reference fixing",75,95,"₹","Difference on $100","₹",x=>100*(x-85),"Compare a published fixing with a booked ₹85 rate. A reference rate may differ from an executable price.");
  model("Domestic rate",0,12,"%","One-year forward","₹",x=>83*(1+x/100)/1.04,"Illustrate covered interest parity with ₹83 spot and 4% foreign interest, ignoring frictions.");
  model("Dollar exposure",1,100,"USD","Rupee value","₹",x=>84*x,"Keep USD/INR at ₹84. Each additional dollar adds the quoted number of rupees.");
  model("Move in paise",-40,40,"paise","FX result","₹",x=>10*x,"A one-paisa move on $1,000 changes rupee value by ₹10. One rupee equals 100 paise.");
  model("EUR/USD in cents",90,125,"cents","EUR/INR","₹",x=>x*.83,"Convert euros to dollars and dollars to rupees. Here each dollar buys ₹83.");
  model("Gold weight",1,31,"g","Metal value","₹",x=>x*6500,"At a fictional ₹6,500 per gram, weight determines gross value before purity adjustments.");
  model("Purity",50,100,"%","Fine gold","g",x=>20*x/100,"Equivalent fine gold equals total weight of 20 grams times the purity fraction.",x=>tileMap(x,"Fine gold  ·  Other metals"));
  model("Silver price",50,120,"₹","Gold/silver ratio","×",x=>7000/x,"Compare prices per gram. A fixed ₹7,000 buys fewer grams of silver as its price rises.");
  lab("oil");
  model("Daily production",60,140,"bbl","Inventory change","bbl",x=>x-100,"If demand is 100 barrels daily, surplus builds inventories and a shortage draws them down.");
  model("Oil move",-12,12,"USD","Contract result","USD",x=>x*50,"A fictional long contract represents 50 barrels. The quoted change applies to every barrel.");
  model("Copper weight",0,100,"%","Blended cost/kg","₹",x=>200+6*x,"Mix ₹800 copper with ₹200 aluminium per kilogram. The weight of each metal determines total input cost.");
  model("Nickel price",10,40,"USD","Basket cost","USD",x=>2*x+15,"An industrial basket holds two kilos of nickel plus lead priced at $15 in total.");
  model("Harvest loss",0,60,"%","Deliverable crop","kg",x=>500*(1-x/100),"A 500 kg crop loses some usable output. Lower deliverable supply can change the local cash market.",x=>tileMap(100-x,"Remaining crop  ·  Harvest lost"));
  model("Gas use",1,50,"MMBtu","Fuel bill","USD",x=>x*3.5,"Gas is quoted here per unit of energy. Multiply consumption by $3.50 per MMBtu.");
  option("A commodity futures call has strike ₹105 and costs ₹4. Model the economic result only. Delivery terms depend on the contract.",p=>call(p,105)-4);
  model("Yen per dollar",120,170,"JPY","INR per 100 yen","₹",x=>8300/x,"Divide ₹83 per dollar by yen per dollar, then scale the cross rate to 100 yen.");
  lab("bond");
  model("Power price",2,12,"₹","Cost for 2 MWh","₹",x=>x*2000,"One megawatt-hour is 1,000 kilowatt-hours. A per-kWh quote scales with total energy delivered.");

  start(9);
  lab("drawdown");
  model("Two equal swings",0,40,"%","Ending ₹100","₹",x=>100*(1+x/100)*(1-x/100),"A percentage rise followed by an equal percentage fall applies to different bases.");
  model("Return deviation",-10,10,"pts","Squared deviation","pt²",x=>x*x,"Variance averages squared distances from the mean, giving large deviations more weight.");
  model("Asset B deviation",-10,10,"pts","Cross product","pt²",x=>3*x,"An off-diagonal covariance entry averages products of paired deviations. Here A is three points above its mean.");
  model("Correlation",-10,10,"tenths","Portfolio volatility","%",x=>Math.sqrt(125+10*x),"Equal weights in assets with 10% and 20% volatility give variance 125 plus 100 times correlation, in squared percentage points.");
  model("Second trade",-20,20,"%","Equity after two","₹",x=>1100*(1+x/100),"Start at ₹1,000. The first trade earns 10%. The next return applies to the updated balance.");
  model("Chance of gain",0,100,"%","Expected change","₹",x=>1.5*x-50,"Weight a ₹100 gain and a ₹50 loss by their probabilities. An expectation is an average across repeated scenarios.");
  lab("mix");
  model("Weight of asset A",0,100,"%","Combined risk","%",x=>Math.hypot(.1*x,.2*(100-x)),"For uncorrelated assets with 10% and 20% volatility, the smallest-risk mix need not be equally split.");
  model("Confidence",90,99,"%","Tail count per 100","#",x=>100-x,"A loss quantile leaves some scenarios beyond the threshold. Value at risk does not measure their severity.",x=>tileMap(x,"Within threshold  ·  Tail scenarios"));
  model("Loss budget",100,500,"₹","Units at ₹10 risk","units",x=>Math.floor(x/10),"Divide a hypothetical loss budget by the assumed per-unit loss and round down. Execution gaps can exceed it.");
  model("Distance to exit",1,25,"₹","Units within ₹500","units",x=>Math.floor(500/x),"A wider assumed adverse move leaves room for fewer units for the same ₹500 scenario.");
  model("Correlated positions",1,10,"positions","Combined loss","₹",x=>250*x,"Assume every holding loses ₹250 in one common shock. Individual limits can accumulate.");
  model("Win probability",40,75,"%","Kelly fraction","%",x=>2*x-100,"For a theoretical even-money bet, the unconstrained Kelly fraction is twice the win probability minus one. Small estimation errors matter.");
  lab("anchor");
  lab("streak");

  start(10);
  lab("expectancy");
  model("Price of A",70,130,"₹","Spread A − B","₹",x=>x-100,"Two related shares can diverge. Here B stays at ₹100. Similar past paths do not guarantee convergence.");
  model("Price of B",40,80,"₹","Pair ratio","×",x=>100/x,"Fix A at ₹100 and divide by B. Compare a ratio with the simple price difference.");
  model("Observed spread",-15,15,"₹","Standard score","#",x=>(x-2)/5,"Subtract a ₹2 historical mean and divide by a ₹5 standard deviation to get a z-score.");
  model("Entry threshold",1,30,"tenths","Distance from mean","₹",x=>x*.5,"With spread deviation ₹5, a threshold of 2.0 deviations lies ₹10 from the mean.");
  model("Distance from mean",0,30,"tenths","Density vs peak","%",x=>100*Math.exp(-x*x/200),"Read a bell curve outward from its centre. Real spread distributions can have heavier tails.");
  model("Exit spread",-10,20,"₹","Short spread P&L","₹",x=>10-x,"Sell one unit of A and buy one of B at a ₹10 spread. Subtract the exit spread, before costs.");
  model("Independent value",0,40,"#","Predicted value","#",x=>1.5*x+3,"A straight line has a slope and an intercept. Add three after multiplying the input by 1.5.");
  model("Observed value",20,60,"#","Regression residual","#",x=>x-40,"A fitted line predicts 40. The vertical difference from that line is the residual.");
  model("Intercept standard error",1,25,"#","Error ratio","×",x=>x/10,"Divide the intercept’s standard error by a regression standard error of 10. Compare this ratio across the two orientations of the pair.");
  sequence("Unit root","Test statistic","Decision","The ADF null hypothesis is a unit root.","Compare the statistic to a critical value for the specified model.","A sufficiently negative statistic rejects the null. Failure to reject cannot prove it.");
  model("Observed value",70,130,"₹","Residual z-score","#",x=>(x-100)/10,"A pair model predicts ₹100. Scale the residual by its historical ₹10 deviation before comparing signals.");
  model("A price change",-15,15,"₹","Two-leg result","₹",x=>x-6,"A fictional long A gains its price change while two short units of B each lose ₹3.");
  lab("cost");
  model("Far-month price",95,120,"₹","Calendar spread","₹",x=>x-103,"Subtract a ₹103 near-month price from the later contract. The same underlying can have two prices.");
  model("Latest price",65,140,"₹","Lookback return","%",x=>100*(x/90-1),"Rank assets over matching periods. Compare a ₹90 starting price with today’s price, ignoring payouts.");

  start(11);
  model("Monthly spending",10,50,"₹k","Monthly surplus","₹k",x=>45-x,"Subtract monthly spending from ₹45,000 take-home pay. A negative surplus uses reserves or borrowing.");
  lab("growth");
  model("Holding years",1,20,"years","Annualised growth","%",x=>100*(2**(1/x)-1),"Find the steady annual growth rate that doubles a lump sum over the selected time.");
  model("Years to retirement",1,35,"years","Future monthly cost","₹",x=>30000*1.05**x,"Inflate today’s ₹30,000 monthly household expenses by a hypothetical 5% each year.");
  model("Retirement length",1,35,"years","Total spending","₹",x=>x*360000,"Assume constant purchasing power and zero real return. Add ₹3.6 lakh a year for each year funded.");
  lab("sip");
  model("Units outstanding",10,100,"units","NAV per unit","₹",x=>10000/x,"Net assets of ₹10,000 divided by units outstanding give the fund’s unit value.");
  model("Top holding",5,50,"%","Exposure per ₹1,000","₹",x=>10*x,"Translate a holding weight in a fact sheet into an amount of your hypothetical investment.",x=>tileMap(x,"Largest holding  ·  Other assets"));
  model("Large companies",0,100,"%","Other holdings","%",x=>100-x,"Look through an equity portfolio to see what share lies outside its large-company bucket.",x=>moneyFlow(100,x,"Large companies  /  Other holdings"));
  model("Sector weight",0,100,"%","Shock contribution","%",x=>-.2*x,"Suppose one sector falls 20% while the rest is flat. Its weight determines the portfolio drag.");
  model("Annual coupon",1,10,"%","Interest per year","₹",x=>10*x,"A ₹1,000 face value bond pays the stated coupon on face value.");
  model("Rate rise",0,5,"pts","Approx. price move","%",x=>-4*x,"Using modified duration of four years, approximate the effect of a yield change. Accuracy falls for large moves.");
  model("Issuer weight",0,40,"%","Portfolio loss","%",x=>.6*x,"A distressed issuer returns 40% of the amount owed. Only that issuer’s share suffers the 60% loss.");
  model("Days held",1,90,"days","Simple accrual","₹",x=>10000*.065*x/365,"Isolate interest accrual on ₹10,000 at 6.5% a year. Market values may also move.");
  model("Bond price",80,120,"₹","Current yield","%",x=>600/x,"Divide an annual ₹6 coupon by the market price. Current yield leaves out repayment gains or losses.");
  model("Index fund return",-5,20,"%","Tracking difference","pts",x=>x-12,"Subtract a 12% benchmark return from the fund return over the same period.");
  model("Futures price",98,108,"₹","Net basis","₹",x=>x-101,"Compare futures with a ₹100 cash purchase and ₹1 combined carrying and execution costs.");
  model("Ending NAV",10,40,"₹","Holding return","%",x=>100*(x/20-1),"With ₹20 starting NAV and no distributions, divide the change by the starting value.");
  model("Starting month",1,6,"month","Three-month return","%",x=>100*([104,99,112,109,114,120][x-1]/[100,101,103,104,99,112][x-1]-1),"Move the same three-month window along one example NAV history. The chosen starting date changes the result.");
  model("Annual fee",0,30,"tenths %","Value after 10 years","₹",x=>10000*(1.09-x/1000)**10,"Deduct a hypothetical expense ratio from a 9% yearly gross return. A fee of ten tenths is 1%.");
  model("Benchmark return",-10,20,"%","Active return","pts",x=>11-x,"Compare a fund’s 11% with a comparable benchmark over exactly the same period.");
  model("Standard deviation",2,25,"%","Sharpe ratio","×",x=>8/x,"Divide an annual excess return of eight percentage points by annual volatility in the same units.");
  model("Downside deviation",1,20,"%","Sortino ratio","×",x=>6/x,"Use a six-point return above target. Only downside deviations enter this risk denominator.");
  model("Top five holdings",10,90,"%","Other holdings","%",x=>100-x,"Check how much of the fund is outside its five biggest holdings before assuming broad diversification.",x=>moneyFlow(100,x,"Top five  /  Other holdings"));
  model("Modified duration",1,12,"years","Rate shock","%",x=>-x*.5,"Estimate price sensitivity to a half-point rise in yields. Also check credit quality separately.");
  model("Common holdings",0,100,"%","Shared exposure","₹",x=>x*100,"Two equal ₹5,000 fund positions each have this weight in the same basket. Their overlapping exposure adds up.");
  model("Factor tilt",0,50,"%","Blended return","%",x=>8+x*.04,"Blend an 8% broad portfolio with a factor basket returning 12%. A tilt changes both return and risk.");
  model("Equity weight",0,100,"%","Portfolio change","%",x=>5-.25*x,"Combine a 20% equity decline with a 5% bond gain. Reweight the same market scenario.");
  model("ETF quote",90,110,"₹","Premium to NAV","%",x=>x-100,"Compare an exchange quote with ₹100 indicative NAV. A negative premium is a discount.");
  model("Inflation",0,15,"%","Real growth","%",x=>100*(1.08/(1+x/100)-1),"Divide a nominal growth factor of 1.08 by the rise in the price level.");
  model("Liquid savings",0,150,"₹k","Expense cover","months",x=>x/25,"Divide accessible reserves by ₹25,000 essential monthly spending.");
  model("Goal funded",0,100,"%","Remaining amount","₹",x=>200000*(1-x/100),"For a ₹2 lakh goal, track the gap after setting aside existing savings.",x=>tileMap(x,"Already saved  ·  Remaining gap"));
  sequence("Mandate","Holdings","Comparison","Read what the fund is designed to own.","Check its latest holdings, exposures and fees.","Pick a benchmark and comparison period that match the mandate.");

  start(13);
  sequence("Inputs","Schedules","Statements","Colour-code assumptions separately from results.","Link volumes, costs and financing to explicit drivers.","Reconcile profit, closing cash and the balance sheet.");
  model("Input in lakhs",0,100,"lakh","Reported crores","cr",x=>x/100,"Standardise worksheet units before linking cells. One crore contains 100 lakh.");
  model("Prior sales",50,150,"₹","Growth to ₹120","%",x=>100*(120/x-1),"Align accounting periods and compare the latest figure against the earlier base.");
  model("Growth rate",-10,25,"%","Next sales","₹",x=>400*(1+x/100),"Turn an assumption into a forecast by applying it to ₹400 historical sales.");
  model("Cost of sales",20,95,"%","Gross margin","%",x=>100-x,"Express direct costs as a share of sales. The balance of each ₹100 is gross profit.",x=>moneyFlow(100,x,"Direct costs  /  Gross profit"));
  lab("model");
  model("Capital spending",0,100,"₹","Closing gross assets","₹",x=>200+x-20,"Roll forward ₹200 opening gross assets by adding purchases and removing ₹20 of disposals at original cost.");
  model("Useful life",2,20,"years","Annual depreciation","₹",x=>900/x,"Spread a ₹1,000 purchase less ₹100 residual value evenly across its useful life.");
  model("Principal repaid",0,120,"₹","Closing debt","₹",x=>120-x,"Combine ₹100 opening debt with ₹20 new borrowing and subtract principal repayments.",x=>moneyFlow(120,x,"Principal repaid  /  Closing debt"));
  model("Dividend",0,40,"₹","Retained this year","₹",x=>40-x,"After ₹40 net profit, distributions reduce how much remains in reserves.",x=>moneyFlow(40,x,"Dividend  /  Retained profit"));
  model("Current earnings",-20,60,"₹","Closing reserves","₹",x=>100+x-10,"Begin with ₹100 accumulated reserves, add this period’s profit or loss and subtract ₹10 distributions.");
  model("Forecast margin",0,40,"%","Operating profit","₹",x=>500*x/100,"Project ₹500 of revenue. Every change in the margin flows through to operating profit.");
  model("Inventory increase",0,80,"₹","Operating cash","₹",x=>60-x,"Start with ₹60 cash earnings. Extra inventory absorbs cash when supplier credit stays fixed.");
  model("Net debt",0,80,"₹","Equity value","₹",x=>150-x,"Move from ₹150 enterprise value to the owners’ claim by subtracting net debt in a simplified capital structure.",x=>moneyFlow(150,x,"Net debt  /  Equity"));
  model("Net borrowing",-20,40,"₹","Equity cash flow","₹",x=>60-8+x,"Start with ₹60 available to the firm. Deduct ₹8 after-tax interest and add net borrowing to obtain FCFE.");
  model("Assumed tax rate",0,40,"%","Interest tax shield","₹",x=>20*x/100,"Assume ₹20 of fully deductible interest and sufficient taxable profits. The tax benefit lowers effective debt cost.");
  model("Equity weight",0,100,"%","Weighted cost","%",x=>6+.06*x,"Blend 12% cost of equity with 6% after-tax debt cost. A perpetual growth model needs growth below its discount rate.");
  model("Discount rate",5,20,"%","Value today","₹",x=>100/(x/100-.03),"Capitalise ₹100 next-year free cash flow at the discount rate less 3% perpetual growth. A narrow gap amplifies valuation changes.");

  start(14);
  model("Eligible loss",0,100,"₹k","Uncovered loss","₹k",x=>Math.max(0,x-65),"An illustrative ₹65,000 policy cap limits the insurer’s payment. Assume no other deductions.");
  sequence("Sales incentive","Conflict","Independent check","A distributor may earn different amounts on two policies.","A larger commission can influence how features are presented.","Compare written exclusions, cover and total cost independently.");
  model("Automatic increase",0,10,"%","Premium in year six","₹",x=>10000*(1+x/100)**5,"Try a default annual premium increase on a ₹10,000 starting payment. Review what extra cover the default buys.");
  lab("copay");
  sequence("Confidence","Evidence","Calibration","Predict whether a treatment is covered.","Locate the benefit definition, exclusions and waiting period.","Compare your prediction with the wording and record uncertainties.");
  model("Eligible treatment cost",10,80,"₹k","Above sub-limit","₹k",x=>Math.max(0,x-35),"An example policy caps one treatment at ₹35,000. Even with a larger overall limit, the excess here falls to the patient.");
  model("First family claim",0,100,"₹k","Shared cover left","₹k",x=>100-x,"A family shares ₹1 lakh in this floater. The first eligible claim reduces the same pool available to the next member.",x=>moneyFlow(100,x,"First claim  /  Remaining family cover"));
  model("Room limit",1,10,"₹k","Room shortfall","₹k",x=>Math.max(0,8-x)*3,"Compare a daily room charge of ₹8,000 for three days with a hypothetical daily cap. Other eligible charges are excluded.");
  model("Restoration amount",0,50,"₹k","Later claim paid","₹k",x=>Math.min(35,x),"Assume the base cover is exhausted and a second eligible ₹35,000 claim can use restored cover under this example policy.");

  start(15);
  model("Market growth",-10,30,"%","Company lead","pts",x=>12-x,"Compare one company growing at 12% with its sector. Separate industry expansion from relative performance.");
  model("Tonnes dispatched",1,100,"t","Profit per tonne","₹",x=>1000-15000/x,"A cement plant earns ₹1,000 contribution per tonne and incurs ₹15,000 fixed cost. More volume spreads that cost.");
  model("Claims incurred",0,140,"₹","Loss ratio","%",x=>100*x/120,"Compare incurred claims with ₹120 of earned insurance premiums.");
  model("Expense ratio",5,45,"%","Combined ratio","%",x=>75+x,"Add expenses to a 75% loss ratio on the same premium base. Above 100% means an underwriting loss in this model.");
  model("Billable hours",0,160,"h","Utilisation","%",x=>x/160*100,"Of 160 available hours in an IT services team, only billed hours count toward this measure.",x=>moneyFlow(160,x,"Billed hours  /  Other hours"));
  model("Vehicle output",0,100,"k","Capacity used","%",x=>x/120*100,"Compare production with capacity of 120,000 vehicles per period.",x=>moneyFlow(120,x,"Vehicles produced  /  Spare capacity"));
  model("Dealer sales",0,100,"cars","Dealer inventory","cars",x=>120-x,"A dealer starts with 40 vehicles and receives 80 more. Retail sales draw down inventory.");
  lab("bank");
  model("Problem loans",0,50,"₹","Gross NPA ratio","%",x=>x/500*100,"Compare loans already classified as non-performing with ₹500 of gross advances.");
  model("Steel price",30,80,"₹k","Spread per tonne","₹k",x=>x-42,"Subtract a fixed ₹42,000 raw-material bill per tonne. Other operating costs still remain.");
  model("Ore cost",10,40,"₹k","Operating surplus","₹k",x=>65-24-x,"Hold steel revenue at ₹65,000 and other costs at ₹24,000 per tonne. Change only iron ore cost.");
  model("Rooms sold",0,100,"rooms","Occupancy","%",x=>x,"A 100-room hotel has one night of inventory. Unsold rooms cannot be carried to tomorrow.",x=>tileMap(x,`${x} booked · ${100-x} vacant`));
  model("Nightly rate",30,90,"hundreds","RevPAR","₹",x=>70*x,"Sell 70 of 100 rooms. Multiply the rate in hundreds of rupees by 70% occupancy to find revenue per available room.");
  model("Store area",10,100,"m²","Sales per m²","₹",x=>50000/x,"Compare retail locations on ₹50,000 sales using floor area to normalise store size.");
  model("Average stock",10,90,"₹k","Stock turnover","×",x=>360/x,"Divide annual cost of goods sold of ₹3.6 lakh by average inventory at cost.");
  model("Units booked",0,100,"homes","Unsold homes","#",x=>120-x,"A project has 120 units. Bookings reduce available inventory before construction or collection finishes.",x=>moneyFlow(120,x,"Booked homes  /  Unsold homes"));
  model("Collection rate",0,100,"%","Cash received","lakh",x=>2*x,"A developer has ₹200 lakh of bookings. Cash collected can differ from bookings and recognised revenue.",x=>tileMap(x,"Collected  ·  Yet to collect"));

  start(16);
  lab("social");
  sequence("Entity type","Social objective","Eligibility review","Identify the legal form of the organisation.","Check who benefits and what activity the programme serves.","Verify the applicable exchange criteria and disclosures before assuming eligibility.");
  model("ZCZP subscriptions",0,100,"units","Funds raised","₹",x=>1000*x,"Each illustrative unit brings ₹1,000 to a project. Zero coupon and zero principal mean no promised interest or capital repayment.");
  sequence("Upfront funder","Verified outcome","Outcome payer","In this development impact bond example, private capital funds a school programme.","An independent evaluator checks how many learners reached the agreed target.","An outcome funder pays according to the verified result and the contract. The initial funder bears performance risk.");

  start(17);
  model("Years contributing",1,40,"years","Contributions","₹",x=>24000*x,"A ₹2,000 monthly pension contribution builds a pool. Isolate the money deposited before investment returns and fees.");
  model("Annual return",0,12,"%","Ten-year value","₹",x=>100000*(1+x/100)**10,"Compare the same ₹1 lakh over the same term at different assumed returns. Products can differ in risk, access and fees.");
  lab("pension");
  model("Illustrative annuity share",0,100,"%","Remaining pot","₹",x=>1000000*(1-x/100),"Divide a ₹10 lakh pot into an annuity purchase and a remainder. This hypothetical split does not establish withdrawal eligibility.",x=>moneyFlow(100,x,"Annuity purchase  /  Remainder"));
  model("Tier II units sold",0,100,"units","Units retained","units",x=>100-x,"Track a separate example Tier II account with 100 units. A redemption reduces only its units.",x=>tileMap(100-x,"Remaining units  ·  Redeemed units"));
  model("Illustrative rate",0,40,"%","Example tax effect","₹",x=>200*x,"Assume an eligible ₹20,000 deduction at a flat hypothetical rate. Actual NPS eligibility depends on regime and circumstances.");
  model("Fee per payment",0,20,"₹","Net annual amount","₹",x=>12*(2000-x),"Deduct a fictional fixed transaction fee from each of twelve ₹2,000 contributions. Actual fee schedules may differ.");
  model("Years until 18",1,18,"years","Deposited by 18","₹",x=>12000*x,"Model a guardian adding ₹1,000 monthly for a minor. Ignore returns, fees and changes to contribution amounts.");
  model("Employer share",0,15,"%","Total per month","₹",x=>1500+300*x,"Combine a ₹1,500 employee contribution and an illustrative employer percentage of ₹30,000 monthly eligible salary.");

  // A choice changes the visible path through the decision, never a predicted return.
  const lenses = {
    P:["Process","Skip the checks","Missing safeguards","A repeatable process makes it easier to spot which step changed.","What rule would you want to see in your log tomorrow?"],
    R:["Risk","Raise the stakes","More at risk","A stronger feeling about the outcome does not shrink the potential loss.","How much could go wrong if the next outcome surprises you?"],
    E:["Evidence","Trust the first story","Blind spot","A convincing explanation can survive in memory even when the data contradicts it.","Which observation could change your mind?"],
    F:["Emotion","Act on the feeling","Reactive choice","A feeling gives information about your state. It cannot establish the next price.","Which part is observable and which part is your interpretation?"],
    H:["Social pressure","Copy the crowd","Borrowed judgement","People can share a view while having different evidence, goals and risk limits.","What would you decide if other opinions were hidden?"],
    D:["Attention","Add more inputs","Divided focus","Attention is finite. Switching between unrelated signals can crowd out the decision you meant to make.","Which input actually changes your next step?"],
    S:["Stress","Push through","Less time to recover","High arousal can compress the time between a cue and your response.","How would you recognise that you need a break?"],
    A:["Adaptation","Repeat the old rule","Mismatch","A familiar approach can depend on conditions that have since changed.","Which assumption should you test again?"],
    G:["Motivation","Judge only the payoff","Hidden progress","An outcome can obscure deliberate improvements and the effects of chance.","Which small improvement could you observe this week?"]
  };
  start(12);
  for (const [code,event,action] of window.MoneyLensDecisions) {
    const [theme,reflex,risk,principle,prompt] = lenses[code];
    const names=["First reaction","Pause","Alternative"];
    const outcomes=[`${reflex} → ${risk}.`,prompt,`${action}. What changes about your decision?`];
    function visual(choice) {
      const branches = [reflex,action].map((text,i)=>{
        const center = i===0 ? 111 : 329;
        const active = choice === i*2;
        const fill = i===0?"#ffb296":"#9de4cd";
        return `<g class="decision-branch" data-branch="${i*2}">
          <path d="M220 61 V81 Q220 92 ${220+(i?12:-12)} 92 H${center} V119" fill="none" stroke="${active?ink:"#aba9ac"}" stroke-width="${active?3:1.5}"/>
          ${rect(center-101,117,202,109,active?fill:"#e6e3dc",13)}
          ${label(center,140,i===0?"IMPULSE":"ALTERNATIVE",12)}
          ${words(text,center,181,22,15)}
          ${dot(center,116,active?gold:"#fcf8ef",7)}</g>`;
      }).join("");
      return [branches+rect(31,4,378,62,ink,14)+
        `<g class="decision-cue">${words(event,220,40,35,17)}</g>`+
        dot(220,83,choice===1?gold:plum,7),outcomes[choice]];
    }
    const [answers,correct]=uniqueAnswers(action,[reflex,"Decide from the last result alone"]);
    module.push({control:"Response",format:x=>names[x],visual,range:[0,2,1],decision:true,
      steps:[[0,event,`Imagine this moment. Follow the impulse branch and notice the risk of a reactive choice. ${principle}`],
        [1,"Pause at the fork",`${prompt} Tap a branch to compare the two responses.`],
        [0,"Rehearse a different response",`If this happens again, how would you put “${action}” into practice?`]],
      task:[`Choose the path that addresses this risk · ${risk.toLowerCase()}.`,2],
      question:`${event}. Which response addresses the trigger?`,answers,correct,
      why:`${action}. ${principle}`,theme});
  }

  const course = [];
  for (const [m,chapters] of window.MoneyLensChapters.entries()) {
    if (rows[m]?.length !== chapters.length) throw Error("Chapter count mismatch in module "+(m+1));
    chapters.forEach(([title,slug],i)=>{
      const item = rows[m][i];
      const id = `m${m+1}c${i+1}`;
      course.push({...item,id,module:m+1,chapter:i+1,title,slug,labId:item.id});
      challenges[id] = item.task;
    });
  }
  return course;
};
