/* The chart runs on the market provider's origin. Learning tools work offline. */
(() => {
  const groups = {
    "India": [
      ["NSE:NIFTY", "Nifty 50", "A broad view of 50 large companies listed on NSE."],
      ["BSE:SENSEX", "Sensex", "A benchmark of 30 large companies listed on BSE."],
      ["NSE:BANKNIFTY", "Bank Nifty", "Tracks major listed Indian banks."],
      ["NSE:INDIAVIX", "India VIX", "Measures expected Nifty volatility, derived from option prices."]
    ],
    "Stocks": [
      ["BSE:RELIANCE", "Reliance", "An Indian conglomerate with energy, retail and telecom businesses."],
      ["BSE:TCS", "TCS", "An Indian information technology services company."],
      ["BSE:HDFCBANK", "HDFC Bank", "An Indian private-sector bank."],
      ["BSE:INFY", "Infosys", "An Indian information technology services company."]
    ],
    "Global": [
      ["FOREXCOM:SPXUSD", "S&P 500 proxy", "A provider’s instrument that tracks the US large-cap benchmark."],
      ["FOREXCOM:NSXUSD", "Nasdaq 100 proxy", "A provider’s instrument that tracks the Nasdaq 100."]
    ],
    "FX & commodities": [
      ["FX_IDC:USDINR", "USD / INR", "Rupees per US dollar. A rising line means one dollar buys more rupees."],
      ["TVC:GOLD", "Gold", "An international gold price in US dollars."],
      ["TVC:USOIL", "WTI crude", "A US crude-oil benchmark, quoted in dollars per barrel."]
    ]
  };
  const instruments = new Map(Object.values(groups).flat().map(entry => [entry[0], entry]));
  const watchlistKey = "moneylens.market-watchlist.v1";
  const intervals = {"15":"15 minutes", "60":"1 hour", "D":"1 day", "W":"1 week"};
  const periods = {"1M":"1 month", "3M":"3 months", "12M":"1 year"};
  const samples = [
    [101,106,98,104,1200], [104,109,103,108,1900], [108,110,102,103,2600],
    [103,105,100,105,1100], [105,112,104,111,2900], [111,114,106,107,2400]
  ];

  function readWatchlist() {
    try {
      const saved = JSON.parse(localStorage.getItem(watchlistKey));
      if (Array.isArray(saved)) return new Set(saved.filter(symbol => instruments.has(symbol)));
    } catch {}
    return new Set(["NSE:NIFTY", "BSE:SENSEX", "FX_IDC:USDINR"]);
  }

  function chartUrl(symbol, interval, style) {
    const widget = new URL("https://www.tradingview-widget.com/embed-widget/advanced-chart/?locale=en");
    widget.hash = encodeURIComponent(JSON.stringify({
      symbol, interval, style, theme:"dark", timezone:"Asia/Kolkata", autosize:true,
      allow_symbol_change:false, hide_side_toolbar:true, hide_top_toolbar:false,
      hide_legend:false, hide_volume:false, save_image:false, backgroundColor:"#111721",
      gridColor:"#222d3a", calendar:false
    }));
    return widget.href;
  }

  function overviewUrl(symbol, name, period) {
    const widget = new URL("https://www.tradingview-widget.com/embed-widget/market-overview/?locale=en");
    widget.hash = encodeURIComponent(JSON.stringify({
      colorTheme:"dark", width:"100%", height:"100%", dateRange:period, showChart:true,
      showSymbolLogo:false, tabs:[{title:"Overview", symbols:[{s:symbol,d:name}]}]
    }));
    return widget.href;
  }

  function show(root, app) {
    const watchlist = readWatchlist();
    let symbol = "BSE:SENSEX";
    root.innerHTML = `
      <div class="market-banner">
        <button class="secondary" data-open-school>Market School <span aria-hidden="true">↗</span></button>
        <button class="secondary" data-jump-learn>Learn the basics <span aria-hidden="true">↓</span></button>
      </div>
      <div class="market-layout">
        <section class="card market-workbench" aria-labelledby="market-instrument">
          <div class="market-instrument">
            <div><p class="market-exchange" data-exchange></p><h2 id="market-instrument"></h2></div>
            <button class="secondary market-save" aria-pressed="false" data-market-save></button>
          </div>
          <p class="page-subtitle" data-instrument-info></p>
          <div class="market-controls">
            <label><span id="market-group-label">Markets</span><select name="market-group" aria-labelledby="market-group-label">${Object.keys(groups).map(group => '<option>'+app.escape(group)+'</option>').join("")}</select></label>
            <label><span id="market-symbol-label">Instrument</span><select name="market-symbol" aria-labelledby="market-symbol-label"></select></label>
            <label><span id="market-period-label">Interval</span><select name="market-interval" aria-labelledby="market-period-label"></select></label>
            <label><span id="market-style-label">Chart type</span><select name="market-style" aria-labelledby="market-style-label"><option value="quick">Overview</option><option value="1">Candles</option><option value="2">Line</option></select></label>
          </div>
          <div class="market-stage" data-feed></div>
          <div class="market-chart-actions">
            <button class="secondary" type="button" data-market-retry>Reload chart</button>
            <a data-fullchart target="_blank" rel="noopener noreferrer">Open full chart ↗</a>
            <a data-exchange-link href="https://data.nseindia.com/indices-benchmarks" target="_blank" rel="noopener noreferrer" hidden>Open NSE market data ↗</a>
          </div>
          <p class="page-subtitle" data-market-status role="status">Chart provided by TradingView. Data may be delayed.</p>
          <p class="page-subtitle" data-chart-help></p>
        </section>
        <aside class="market-sidebar" aria-label="Market tools">
          <section class="card market-watchlist"><h2>Watchlist</h2><div data-watchlist></div><p data-watch-status role="status"></p></section>
          <section class="card market-read"><h2>Read the chart</h2>
            <ol><li><strong>Start with daily.</strong> Each candle covers one trading day. Weekly candles show the broader trend.</li>
            <li><strong>Inspect a candle.</strong> Hover on Mac or touch and hold on iPhone to read open, high, low and close.</li>
            <li><strong>Add an indicator.</strong> In the full chart, start with a moving average for trend or RSI for momentum.</li></ol>
            <a href="https://kite.trade/docs/kite/charting/" target="_blank" rel="noopener noreferrer">Kite charting guide ↗</a>
          </section>
          <section class="card"><h2>Market calendars</h2><ul class="tool-sources">
            <li><a href="https://data.nseindia.com/primary-market" target="_blank" rel="noopener noreferrer">IPOs and public issues ↗</a></li>
            <li><a href="https://www.nseindia.com/companies-listing/corporate-filings-event-calendar" target="_blank" rel="noopener noreferrer">Results and board meetings ↗</a></li>
            <li><a href="https://www.tradingview.com/economic-calendar/" target="_blank" rel="noopener noreferrer">Economic calendar ↗</a></li>
            <li><a href="https://data.nseindia.com/market-radar" target="_blank" rel="noopener noreferrer">Movers and market breadth ↗</a></li>
          </ul></section>
          <section class="card"><h2>Economy &amp; releases</h2><ul class="tool-sources">
            <li><a href="https://www.rbi.org.in/" target="_blank" rel="noopener noreferrer">RBI policy and the rupee</a></li>
            <li><a href="https://www.mospi.gov.in/" target="_blank" rel="noopener noreferrer">India inflation and GDP</a></li>
            <li><a href="https://www.nseindia.com/" target="_blank" rel="noopener noreferrer">NSE indices and disclosures</a></li>
          </ul></section>
        </aside>
      </div>
      <div class="market-extras">
        <section class="card market-learn" tabindex="-1" data-market-learn>
          <h2>Practise reading candles</h2><p class="page-subtitle">Choose a candle to see how its price moved. These six sessions use fictional data.</p>
          <div class="candle-lesson" role="group" aria-label="Six fictional trading sessions"></div>
          <p class="lesson-result" data-candle-result role="status"></p>
          <details><summary>What do the body and wicks mean?</summary><p>The body spans the open and close. The wick reaches the high and low. A rising candle closes above its open, and a falling candle closes below it.</p></details>
          <details><summary>How do I use volume and moving averages?</summary><p>Volume shows how much traded during a period. Compare it with recent periods for the same instrument. A moving average smooths past closing prices and reacts with a delay. Some index and FX charts have no exchange volume.</p></details>
          <details><summary>What are RSI, MACD and VWAP?</summary><p>RSI summarises momentum on a 0–100 scale. MACD compares two moving averages to highlight changes in momentum. VWAP is an average price weighted by traded volume, typically reset each session. These measures can disagree.</p></details>
          <a href="https://zerodha.com/varsity/module/technical-analysis/" target="_blank" rel="noopener noreferrer">Read the Zerodha Varsity lessons ↗</a>
        </section>
        <section class="card market-scenarios"><h2>Scenario lab</h2>
          <p class="page-subtitle">Explore how oil, exchange rates, volatility and inflation affect different amounts.</p>
          <form class="tool-fields">
            <label>Oil price change %<input name="oil" type="number" step="any" min="-100" value="5"></label>
            <label>USD/INR change %<input name="fx" type="number" step="any" min="-100" value="2"></label>
            <label>Annual volatility %<input name="vol" type="number" step="any" min="0" value="15"></label>
            <label>Days<input name="days" type="number" step="1" min="1" value="30"></label>
            <label>Nominal rate %<input name="nominal" type="number" step="any" min="-99.99" value="6"></label>
            <label>Inflation %<input name="inflation" type="number" step="any" min="-99.99" value="4"></label>
          </form><p aria-live="polite" data-scenario></p>
        </section>
      </div>`;

    const group = root.querySelector('[name="market-group"]');
    const picker = root.querySelector('[name="market-symbol"]');
    const interval = root.querySelector('[name="market-interval"]');
    const style = root.querySelector('[name="market-style"]');
    const pin = root.querySelector("[data-market-save]");
    const status = root.querySelector("[data-market-status]");

    function loadChart() {
      const feed = root.querySelector("[data-feed]");
      const [code, name] = instruments.get(symbol);
      const overview = style.value === "quick";
      const link = new URL("https://www.tradingview.com/chart/");
      link.searchParams.set("symbol", code);
      link.searchParams.set("interval", overview ? "D" : interval.value);
      root.querySelector("[data-fullchart]").href = link.href;
      const externalOnly = code.startsWith("NSE:");
      root.querySelector("[data-exchange-link]").hidden = !externalOnly;
      root.querySelector("[data-market-retry]").hidden = externalOnly;
      root.querySelector(".market-stage").hidden = externalOnly;
      root.querySelector("[data-chart-help]").textContent = externalOnly
        ? "TradingView restricts this NSE symbol in embeds. Open its full chart for candles and indicators, or view the exchange’s market data."
        : "Blank chart or data error? Try Overview, the daily interval, or open the full chart.";
      if (externalOnly) {
        feed.replaceChildren();
        status.textContent = "";
        return;
      }
      status.textContent = "Chart provided by TradingView. Data may be delayed.";
      if (!navigator.onLine) {
        feed.textContent = "You’re offline. Reconnect and choose Reload chart to see prices.";
        return;
      }
      const frame = document.createElement("iframe");
      frame.title = name + " chart";
      frame.className = "market-feed";
      frame.referrerPolicy = "no-referrer";
      frame.src = overview ? overviewUrl(symbol, name, interval.value) : chartUrl(symbol, interval.value, style.value);
      frame.onerror = () => { status.textContent = "The chart could not load. Reload it or open the full chart."; };
      feed.replaceChildren(frame);
    }

    function refreshPeriods() {
      const overview = style.value === "quick";
      const options = overview ? periods : intervals;
      const selected = options[interval.value] ? interval.value : overview ? "3M" : "D";
      root.querySelector("#market-period-label").textContent = overview ? "Lookback" : "Interval";
      interval.replaceChildren(...Object.entries(options).map(([value,label]) => new Option(label,value)));
      interval.value = selected;
    }

    function refreshWatchlist() {
      pin.textContent = watchlist.has(symbol) ? "★ Saved" : "☆ Save";
      pin.setAttribute("aria-pressed", String(watchlist.has(symbol)));
      const container = root.querySelector("[data-watchlist]");
      container.innerHTML = [...watchlist].map(saved => `<button class="market-watch-row" data-symbol="${saved}" ${saved === symbol ? 'aria-current="true"' : ""}><span>${app.escape(instruments.get(saved)[1])}<small>${saved}</small></span><span aria-hidden="true">›</span></button>`).join("")
        || '<p class="page-subtitle">Save an instrument to keep it here.</p>';
    }

    function choose(next) {
      symbol = next;
      const [code, name, info] = instruments.get(symbol);
      group.value = Object.keys(groups).find(category => groups[category].some(entry => entry[0] === symbol));
      picker.replaceChildren(...groups[group.value].map(([id, label]) => new Option(label, id)));
      picker.value = symbol;
      root.querySelector("[data-exchange]").textContent = code;
      root.querySelector("#market-instrument").textContent = name;
      root.querySelector("[data-instrument-info]").textContent = info;
      const externalOnly = code.startsWith("NSE:");
      interval.closest("label").hidden = style.closest("label").hidden = externalOnly;
      style.value = "1";
      refreshPeriods();
      refreshWatchlist();
      loadChart();
    }

    group.onchange = () => choose(groups[group.value][0][0]);
    picker.onchange = () => choose(picker.value);
    interval.onchange = root.querySelector("[data-market-retry]").onclick = loadChart;
    style.onchange = () => {
      refreshPeriods();
      loadChart();
    };
    root.querySelector("[data-watchlist]").onclick = event => {
      const row = event.target.closest("[data-symbol]");
      if (row) choose(row.dataset.symbol);
    };
    pin.onclick = () => {
      if (watchlist.has(symbol)) watchlist.delete(symbol);
      else watchlist.add(symbol);
      refreshWatchlist();
      try {
        localStorage.setItem(watchlistKey, JSON.stringify([...watchlist]));
        root.querySelector("[data-watch-status]").textContent = "";
      } catch {
        root.querySelector("[data-watch-status]").textContent = "This change is saved for this visit.";
      }
    };
    root.querySelector("[data-open-school]").onclick = () => app.navigate("learn");
    root.querySelector("[data-jump-learn]").onclick = () => root.querySelector("[data-market-learn]").focus();
    choose(symbol);
    setupPractice(root);
    setupScenario(root);
  }

  function setupPractice(root) {
    const lesson = root.querySelector(".candle-lesson");
    lesson.innerHTML = samples.map(([open, high, low, close, volume], index) => `
      <button type="button" class="lesson-candle ${close >= open ? "rising" : "falling"}" aria-label="Session ${index+1}" aria-pressed="false" data-session="${index}">
        <span class="candle-mark" aria-hidden="true" style="--high:${(115-high)*5}%;--low:${(115-low)*5}%;--top:${(115-Math.max(open,close))*5}%;--bottom:${(115-Math.min(open,close))*5}%"></span>
        <span class="candle-volume" aria-hidden="true" style="--volume:${volume/30}%"></span>
        <span aria-hidden="true">${index+1}</span>
      </button>`).join("");
    function select(index) {
      const [open, high, low, close, volume] = samples[index];
      lesson.querySelector('[aria-pressed="true"]')?.setAttribute("aria-pressed","false");
      lesson.children[index].setAttribute("aria-pressed","true");
      root.querySelector("[data-candle-result]").textContent =
        `Session ${index+1} · Open ₹${open} · High ₹${high} · Low ₹${low} · Close ₹${close} · Volume ${volume.toLocaleString("en-IN")} · Closed ₹${Math.abs(close-open)} ${close >= open ? "higher" : "lower"} than it opened.`;
    }
    lesson.onclick = event => {
      const candle = event.target.closest("[data-session]");
      if (candle) select(Number(candle.dataset.session));
    };
    select(0);
  }

  function setupScenario(root) {
    const form = root.querySelector(".market-scenarios form");
    const result = root.querySelector("[data-scenario]");
    function update() {
      const fields = Array.from(form.querySelectorAll("input"));
      if (fields.some(field => !field.value || !field.validity.valid)) {
        result.textContent = "Enter valid values for all six inputs.";
        return;
      }
      const [oil, fx, vol, days, nominal, inflation] = fields.map(field => field.valueAsNumber);
      const oilCost = ((1 + oil / 100) * (1 + fx / 100) - 1) * 100;
      const move = vol * Math.sqrt(days / 365);
      const real = ((1 + nominal / 100) / (1 + inflation / 100) - 1) * 100;
      result.textContent = `Oil cost in rupees ${oilCost.toFixed(2)}% · Approximate volatility ±${move.toFixed(2)}% · Real rate ${real.toFixed(2)}%`;
    }
    form.addEventListener("input", update);
    form.onsubmit = event => event.preventDefault();
    update();
  }

  window.MoneyLensMarket = {show};
})();
