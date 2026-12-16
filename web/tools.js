/* Browse-only market embeds and local money tools for the More tab. */
(() => {
  const entries = [
    ["market", "Market Pulse", "↗"],
    ["coach", "Spending coach", "◉"],
    ["pay", "Pay someone by UPI", "▦"],
    ["portfolio", "Portfolio", "▣"],
    ["bills", "Bills", "◫"],
    ["sources", "Sources, sync & backups", "↔"],
    ["security", "Security", "◇"]
  ];
  const extraPages = new Set(entries.filter(([id]) => id !== "pay").map(([id]) => id));
  const privacyKey = "moneylens.web-privacy-cover.v1";

  function readRows(key) {
    const raw = localStorage.getItem(key);
    if (raw === null) return [];
    const rows = JSON.parse(raw);
    if (!Array.isArray(rows) || rows.some(row => !row || typeof row.id !== "string")) {
      throw Error("Stored entries could not be read.");
    }
    return rows;
  }

  function privacyEnabled() {
    try { return localStorage.getItem(privacyKey) === "on"; } catch { return false; }
  }

  function showPrivacyCover() {
    if (document.getElementById("privacyCover")) return;
    const cover = document.createElement("dialog");
    cover.id = "privacyCover";
    cover.className = "privacy-cover";
    cover.innerHTML = '<h1>MoneyLens</h1><p>Screen hidden</p><button class="primary">Show MoneyLens</button>';
    const app = document.getElementById("app");
    if (app) app.inert = true;
    document.body.append(cover);
    cover.addEventListener("cancel", event => event.preventDefault());
    cover.showModal();
    cover.querySelector("button").onclick = () => {
      cover.close();
      cover.remove();
      if (app) app.inert = false;
    };
  }

  document.addEventListener("visibilitychange", () => {
    if (document.hidden && privacyEnabled()) showPrivacyCover();
  });

  function market(root) {
    root.innerHTML = `
      <section class="card">
        <h2>India and world markets</h2>
        <p class="page-subtitle">Prices and charts from TradingView. Availability and delays vary by market.</p>
        <div data-feed></div>
        <p><a href="https://www.tradingview.com/markets/" target="_blank" rel="noopener noreferrer">Open TradingView markets</a></p>
      </section>
      <section class="card">
        <h2>Economic releases</h2>
        <ul class="tool-sources">
          <li><a href="https://www.rbi.org.in/" target="_blank" rel="noopener noreferrer">RBI policy and the rupee</a></li>
          <li><a href="https://www.mospi.gov.in/" target="_blank" rel="noopener noreferrer">India inflation and GDP</a></li>
          <li><a href="https://www.nseindia.com/" target="_blank" rel="noopener noreferrer">NSE indices and disclosures</a></li>
        </ul>
      </section>
      <section class="card">
        <h2>Scenario lab</h2>
        <p class="page-subtitle">Change the inputs to explore hypothetical moves.</p>
        <form class="tool-fields">
          <label>Oil price change %<input name="oil" type="number" step="any" min="-100" value="5"></label>
          <label>USD/INR change %<input name="fx" type="number" step="any" min="-100" value="2"></label>
          <label>Annual volatility %<input name="vol" type="number" step="any" min="0" value="15"></label>
          <label>Days<input name="days" type="number" step="1" min="1" value="30"></label>
          <label>Nominal rate %<input name="nominal" type="number" step="any" min="-99.99" value="6"></label>
          <label>Inflation %<input name="inflation" type="number" step="any" min="-99.99" value="4"></label>
        </form>
        <p aria-live="polite" data-scenario></p>
      </section>`;
    const feed = root.querySelector("[data-feed]");
    if (navigator.onLine) {
      const widget = new URL("https://www.tradingview-widget.com/embed-widget/market-overview/?locale=en");
      widget.hash = encodeURIComponent(JSON.stringify({
        colorTheme: "dark", isTransparent: true, width: "100%", height: 500,
        showChart: true, showSymbolLogo: false, dateRange: "3M",
        tabs: [
          {title:"India", symbols:[
            {s:"NSE:NIFTY", d:"Nifty 50"}, {s:"BSE:SENSEX", d:"Sensex"},
            {s:"NSE:BANKNIFTY", d:"Bank Nifty"}, {s:"NSE:INDIAVIX", d:"India VIX"}
          ]},
          {title:"Global", symbols:[
            {s:"FOREXCOM:SPXUSD", d:"S&P 500 proxy"}, {s:"FOREXCOM:NSXUSD", d:"Nasdaq 100 proxy"},
            {s:"INDEX:NKY", d:"Nikkei 225"}
          ]},
          {title:"FX & commodities", symbols:[
            {s:"FX_IDC:USDINR", d:"USD / INR"}, {s:"TVC:USOIL", d:"WTI crude"}, {s:"TVC:GOLD", d:"Gold"}
          ]}
        ]
      }));
      const frame = document.createElement("iframe");
      frame.title = "TradingView quotes for India and world markets";
      frame.className = "market-feed";
      // Load the provider's document on its own origin so it cannot access MoneyLens storage.
      frame.referrerPolicy = "no-referrer";
      frame.src = widget.href;
      feed.append(frame);
    } else {
      feed.textContent = "Connect to the internet to load market quotes.";
    }
    const form = root.querySelector("form");
    function updateScenario() {
      const fields = Array.from(form.querySelectorAll("input"));
      const result = root.querySelector("[data-scenario]");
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
    form.addEventListener("input", updateScenario);
    form.onsubmit = event => event.preventDefault();
    updateScenario();
  }

  function coach(root, app) {
    root.innerHTML = `
      <section class="card">
        <h2>Ask about your spending</h2>
        <p class="page-subtitle">Answers use the transactions on this device.</p>
        <div class="tool-chips">
          <button class="secondary" data-question="How much did I spend this month?">This month</button>
          <button class="secondary" data-question="What did I spend most on?">Top categories</button>
          <button class="secondary" data-question="How much did I spend on subscriptions?">Subscriptions</button>
          <button class="secondary" data-question="What if I cut spending by 10%?">Savings estimate</button>
        </div>
        <form class="expense-editor"><label>Your question<input name="question" required maxlength="200"></label>
          <button class="primary">Ask</button></form>
        <p data-answer role="status"></p>
      </section>`;
    const currentMonth = app.today().slice(0, 7);
    const rows = app.expenses.filter(row => row.date?.startsWith(currentMonth));
    const total = rows.reduce((sum, row) => sum + row.amount, 0);
    const categories = app.categories(rows);
    function answer(question) {
      const query = question.trim().toLowerCase();
      const savings = query.match(/(\d+(?:\.\d+)?)\s*%/);
      let result = "Try asking about this month, your biggest categories, subscriptions, or a spending cut.";
      if (savings && /sav|cut|reduc|what if/.test(query) && Number(savings[1]) <= 100) {
        const saved = total * Number(savings[1]) / 100;
        result = `On this month's recorded spending, a ${savings[1]}% cut would save ${app.money(saved)}. Repeating that every month would save ${app.money(saved * 12)} over a year.`;
      } else if (/most|top categor|breakdown/.test(query)) {
        result = categories.length ? "Top categories this month · " + categories.slice(0, 3)
          .map(row => row.name + " " + app.money(row.value)).join(" · ") : "No spending recorded this month.";
      } else if (/subscription/.test(query)) {
        const amount = categories.filter(row => /subscription/i.test(row.id)).reduce((sum, row) => sum + row.value, 0);
        result = `You recorded ${app.money(amount)} in subscription spending this month.`;
      } else if (/this month|how much.*spend/.test(query)) {
        result = `You recorded ${app.money(total)} across ${rows.length} expenses this month.`;
      }
      root.querySelector("[data-answer]").textContent = result;
    }
    const form = root.querySelector("form");
    form.onsubmit = event => { event.preventDefault(); answer(form.elements.question.value); };
    root.querySelectorAll("[data-question]").forEach(button => button.onclick = () => {
      form.elements.question.value = button.dataset.question;
      answer(button.dataset.question);
    });
  }

  function renderListTool(root, config) {
    let rows;
    try { rows = readRows(config.key); }
    catch {
      root.textContent = "Could not open your saved entries. The stored data is preserved.";
      return;
    }
    let editing = null;
    const draw = () => {
      root.innerHTML = config.summary(rows) + `<section class="card"><h2>${config.title}</h2>
        <div data-tool-rows>${config.list(rows)}</div></section>
        <section class="card"><h2>${editing ? config.editLabel : config.addLabel}</h2>
          <form class="tool-fields">${config.fields(editing)}<div class="actions">
            <button class="primary">Save</button>${editing ? '<button class="secondary" type="button" data-cancel>Cancel</button>' : ""}
          </div></form><p data-tool-status role="status"></p></section>`;
      const form = root.querySelector("form");
      function save(next) {
        try {
          localStorage.setItem(config.key, JSON.stringify(next));
          rows = next;
          editing = null;
          draw();
          root.querySelector("[data-tool-status]").textContent = "Saved.";
        } catch {
          root.querySelector("[data-tool-status]").textContent = "Could not save. Check browser storage and try again.";
        }
      }
      form.onsubmit = event => {
        event.preventDefault();
        const row = config.read(form, editing);
        if (!row) { root.querySelector("[data-tool-status]").textContent = "Check all fields before saving."; return; }
        save(editing ? rows.map(value => value.id === editing.id ? row : value) : [...rows, row]);
      };
      root.querySelector("[data-cancel]")?.addEventListener("click", () => { editing = null; draw(); });
      root.querySelector("[data-tool-rows]").onclick = event => {
        const button = event.target.closest("button[data-entry]");
        const row = rows.find(value => value.id === button?.dataset.entry);
        if (!row) return;
        switch (button.dataset.action) {
          case "edit":
            editing = row;
            draw();
            root.querySelector("form").scrollIntoView({block:"nearest"});
            break;
          case "remove":
            if (confirm("Remove this entry from this device?")) save(rows.filter(value => value.id !== row.id));
            break;
          case "paid":
            save(rows.map(value => value.id === row.id ? config.markPaid(row) : value));
            break;
        }
      };
    };
    draw();
  }

  function entryButtons(id, app, paid = false) {
    const safeID = app.escape(id);
    return `<div class="actions">
      ${paid ? `<button class="secondary" data-entry="${safeID}" data-action="paid">Mark paid</button>` : ""}
      <button class="secondary" data-entry="${safeID}" data-action="edit">Edit</button>
      <button class="secondary" data-entry="${safeID}" data-action="remove">Remove</button>
    </div>`;
  }

  function portfolio(root, app) {
    const kinds = ["Equity", "Mutual fund", "ETF", "Fixed income", "Gold", "Cash", "Other"];
    renderListTool(root, {
      key:"moneylens.web-holdings.v1", title:"Holdings", editLabel:"Edit holding", addLabel:"Add holding",
      summary(rows) {
        const value = rows.reduce((sum, row) => sum + row.units * row.price, 0);
        const invested = rows.reduce((sum, row) => sum + row.units * row.cost, 0);
        const allocation = new Map();
        for (const row of rows) allocation.set(row.kind, (allocation.get(row.kind) || 0) + row.units * row.price);
        return `<section class="card"><h2>Portfolio value</h2><p class="tool-total">${app.money(value)}</p>
          <p>Invested ${app.money(invested)} · Gain/loss ${app.money(value - invested)}</p>
          ${[...allocation].map(([kind, part]) => `<p>${app.escape(kind)} · ${value ? (part / value * 100).toFixed(1) : "0"}%</p>`).join("")}
          <p class="page-subtitle">Values use the prices you enter.</p></section>`;
      },
      list(rows) {
        if (!rows.length) return "<p>No holdings yet.</p>";
        return rows.map(row => `<div class="tool-record"><strong>${app.escape(row.name)}</strong>
          <p>${app.escape(row.kind)} · ${app.money(row.units * row.price)}</p>${entryButtons(row.id,app)}</div>`).join("");
      },
      fields(row) {
        return `<label>Name<input name="name" required maxlength="100" value="${app.escape(row?.name || "")}"></label>
          <label>Type<select name="kind">${kinds.map(kind => `<option ${row?.kind === kind ? "selected" : ""}>${kind}</option>`).join("")}</select></label>
          <label>Units<input name="units" required type="number" min="0.000001" step="any" value="${row?.units ?? ""}"></label>
          <label>Average cost ₹<input name="cost" required type="number" min="0" step="any" value="${row?.cost ?? ""}"></label>
          <label>Current price ₹<input name="price" required type="number" min="0" step="any" value="${row?.price ?? ""}"></label>`;
      },
      read(form, row) {
        const name = form.elements.name.value.trim(), kind = form.elements.kind.value;
        const units = form.elements.units.valueAsNumber, cost = form.elements.cost.valueAsNumber, price = form.elements.price.valueAsNumber;
        if (!name || !kinds.includes(kind) || units <= 0 || cost < 0 || price < 0 ||
            ![units,cost,price,units * cost,units * price].every(Number.isFinite)) return null;
        return {id:row?.id ?? app.id(),name,kind,units,cost,price};
      }
    });
  }

  function nextBillDate(date, day) {
    const [year, month] = date.split("-").map(Number);
    const lastDay = new Date(Date.UTC(year, month + 1, 0)).getUTCDate();
    return new Date(Date.UTC(year, month, Math.min(day, lastDay))).toISOString().slice(0, 10);
  }

  function bills(root, app) {
    const today = app.today();
    renderListTool(root, {
      key:"moneylens.web-bills.v1", title:"Bill reminders", editLabel:"Edit bill", addLabel:"Add bill",
      summary(rows) {
        const unpaid = rows.filter(row => !row.paid);
        const due = unpaid.filter(row => row.due <= today);
        return `<section class="card"><h2>Upcoming bills</h2><p class="tool-total">${app.money(unpaid.reduce((sum,row) => sum + row.amount, 0))}</p>
          <p>${due.length} due today or overdue</p></section>`;
      },
      list(rows) {
        if (!rows.length) return "<p>No bills added yet.</p>";
        return [...rows].sort((a,b) => Number(a.paid) - Number(b.paid) || a.due.localeCompare(b.due)).map(row =>
          `<div class="tool-record"><strong>${app.escape(row.name)} · ${app.money(row.amount)}</strong>
          <p>${row.paid ? "Paid" : "Due " + app.escape(row.due)}${row.monthly ? " · Monthly" : ""}</p>${entryButtons(row.id, app, !row.paid)}</div>`).join("");
      },
      fields(row) {
        return `<label>Bill name<input name="name" required maxlength="100" value="${app.escape(row?.name || "")}"></label>
          <label>Amount ₹<input name="amount" required type="number" min="0.01" step="0.01" value="${row?.amount ?? ""}"></label>
          <label>Due date<input name="due" type="date" required value="${app.escape(row?.due || today)}"></label>
          <label class="tool-toggle"><input name="monthly" type="checkbox" ${row?.monthly ? "checked" : ""}> Repeat every month</label>`;
      },
      read(form, row) {
        const name = form.elements.name.value.trim(), amount = form.elements.amount.valueAsNumber;
        const due = form.elements.due.value, monthly = form.elements.monthly.checked;
        if (!name || !Number.isFinite(amount) || amount <= 0 || !/^\d{4}-\d{2}-\d{2}$/.test(due)) return null;
        const day = row?.due === due ? row.day : Number(due.slice(-2));
        return {id:row?.id ?? app.id(),name,amount,due,monthly,day,paid:row?.paid ?? false};
      },
      markPaid(row) {
        return row.monthly ? {...row,due:nextBillDate(row.due, row.day)} : {...row,paid:true};
      }
    });
  }

  function sources(root, app) {
    root.innerHTML = `<section class="card"><h2>Encrypted transaction sync</h2>
      <p>Export a passphrase-protected transaction file or import one from another MoneyLens device. Portfolio and bills are stored separately on this browser.</p>
      <button class="primary" data-sync>Open encrypted sync</button></section>
      <section class="card"><h2>Receipt and payment sources</h2>
      <p>Import a photo, PDF or pasted receipt, or scan a UPI QR to create a pending payment.</p>
      <div class="actions"><button class="secondary" data-import>Import receipt</button><button class="secondary" data-pay>Scan and Pay</button></div></section>`;
    root.querySelector("[data-sync]").onclick = app.sync;
    root.querySelector("[data-import]").onclick = () => app.navigate("import");
    root.querySelector("[data-pay]").onclick = app.pay;
  }

  function security(root, app) {
    root.innerHTML = `<section class="card"><h2>Screen privacy</h2>
      <label class="tool-toggle"><input type="checkbox" ${privacyEnabled() ? "checked" : ""}> Hide the screen when switching apps</label>
      <p class="page-subtitle">Reveal the screen with a tap. This browser cover is separate from the native Face ID lock.</p>
      <button class="secondary" data-hide>Hide screen now</button>
      <p role="status" data-privacy-status></p></section>
      <section class="card"><h2>Back up transactions</h2>
        <p>Use an encrypted sync file to keep a copy on another device.</p>
        <button class="primary" data-sync>Open encrypted sync</button></section>`;
    root.querySelector("input").onchange = event => {
      try { localStorage.setItem(privacyKey, event.target.checked ? "on" : "off"); }
      catch { root.querySelector("[data-privacy-status]").textContent = "Could not save this preference."; }
    };
    root.querySelector("[data-hide]").onclick = showPrivacyCover;
    root.querySelector("[data-sync]").onclick = app.sync;
  }

  const screens = {market, coach, portfolio, bills, sources, security};
  window.MoneyLensTools = {
    entries,
    extraPages,
    show(id, root, app) { screens[id]?.(root, app); }
  };
})();
