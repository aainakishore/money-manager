# MoneyLens - Future Roadmap (AA, AI Coach, Automation)
### Product + technical plan for the next feature wave

---

## Vision

Keep MoneyLens local-first and item-first, while adding smart automation that reduces manual work and gives better decisions.

---

## Implementation status (live)

### Implemented

- AI Coach (deterministic + local LLM mode + endpoint test + memory modes)
- Month-over-month comparison
- What-if savings calculator
- Unusual spend alerts
- Subscription audit + persisted actions
- Merchant trend chart + drilldown
- Goal buckets + progress ring
- Smart dedupe + manual review queue
- Receipt-to-items diff
- Face ID lock + security toggle
- UPI deep-link pay handoff + QR-image parse + pending confirmation queue
- Export pack (JSON/CSV) + encrypted backup/restore preview
- Net worth + liabilities layer (assets/liabilities, snapshots, 30/90 day forecast)
- Encrypted at-rest storage (AES-GCM + Keychain key)
- Portfolio analytics (XIRR, CAGR, drawdown, allocation, tax preview, rebalance alerts)
- CAS import → holdings conversion
- AI action queue (weekly top-3 highest-impact actions)
- Monthly journal generator
- Fraud anomaly detector (late-night, first-time large, 5x average)
- Cashback hints by merchant
- Bills cockpit (due-date radar, overdue flags, recurring auto-bump)
- Panic lock + sensitive value redaction toggle
- Consent ledger (grant/revoke records)
- Audit log (encrypted, last 500 events)
- Broker connector framework with mock Kite / Groww / INDmoney imports + consent recording
- Corporate actions engine (splits, bonuses, dividends, mergers)
- Family mode (CloudKit-based aggregate sharing with private item-level data)
- Device integrity heuristics surfaced in Security Center
- Clipboard guard with TTL auto-clear and explicit clear control
- WidgetKit setup guide with drop-in template and App Group instructions

### Not yet implemented

- Live broker API credentials and production OAuth flows (requires partner approval)
- Widget extension target creation in Xcode (one-time UI step, code provided)
- Real-time market data feed for auto-fetching prices (currently manual entry)

### One-by-one execution order (active)

1. Security core v1 (encryption at rest + key management + audit groundwork)
2. Net worth + liabilities layer
3. Broker/CAS ingestion v2
4. Portfolio analytics + tax preview
5. AI action queue + goal optimizer

---

## Prioritized backlog

| Priority | Feature | Effort | Why now |
|---|---|---:|---|
| P0 | AI Spending Coach (offline, on-device) | Medium | Highest user value from existing transaction data |
| P0 | Month-over-month comparison | Easy | Immediate clarity with current dataset |
| P0 | "What if" savings calculator | Easy | Actionable behavior nudges |
| P1 | Home screen widget (today + budget left) | Medium | Daily visibility without opening app |
| P1 | Siri Shortcut / App Intents (`log Rs X at Merchant`) | Medium | Fast capture and voice UX |
| P1 | Unusual spend alerts | Medium | Early warning system for overspending |
| P1 | Merchant price history chart | Medium | Strong differentiation for item-level tracking |
| P2 | Subscription audit | Medium | Finds waste and recurring leaks |
| P2 | CAS portfolio import (CAMS/KFintech PDF) | Medium/Hard | Expands from spending to investments |
| P3 | Account Aggregator (AA) integration | Hard (external process) | Long-term bank-grade data sync |

---

## 1) Account Aggregator (AA) integration

### What it is

Account Aggregator is RBI-regulated open banking infrastructure in India.
Major banks (HDFC, SBI, ICICI, Axis, and others) support it. Users provide consent, and a registered Financial Information User (FIU) can fetch financial data.

### Reality check

- This is the correct long-term architecture for bank-history ingestion.
- It requires FIU onboarding with Sahamati and regulated ecosystem partners.
- Setup takes weeks and includes legal + compliance paperwork.

### Recommended rollout

1. **Discovery**
   - Choose an AA partner/aggregator that provides SDK + consent flows.
   - Confirm required artifacts: FIU registration, security controls, audit readiness.
2. **Integration shell**
   - Add "Connect Bank via AA" entry point in app settings.
   - Implement consent status UI only (no transaction import yet).
3. **Read-only transaction import**
   - Pull last 90 days into `TransactionSource.bankFeed`.
   - Mark all entries with source metadata and consent timestamp.
4. **Merge + dedupe layer**
   - Reconcile AA transactions with SMS/manual imports by merchant+amount+time windows.

### Risks

- Non-technical dependency (onboarding timeline).
- Consent UX complexity and revocation handling.
- Data normalization variance across FIPs.

---

## 2) AI Spending Coach (offline, local)

### Product behavior

A chat interface over user data for natural questions:
- "Why did May cost so much?"
- "What is my weekly average on food?"
- "Am I on track this month?"

### Architecture (local-first)

- Keep inference offline where possible.
- Convert transactions into compact analytics context (monthly totals, category trends, top merchants, anomalies).
- Feed summary context to on-device LLM runtime (or rule+template fallback when no local model available).

### Suggested phases

1. **Coach v1 (deterministic, no LLM required)**
   - Intent templates for top questions.
   - Fast, zero-cost, predictable answers.
2. **Coach v2 (hybrid)**
   - Local LLM for phrasing; calculations remain deterministic.
3. **Coach v3 (fully conversational memory)**
   - Follow-up questions with cached context windows.

### Guardrails

- Never fabricate numbers; all numeric answers from deterministic calculators.
- Explain confidence and date range in each answer.
- No cloud upload by default.

---

## 3) Siri Shortcut via App Intents

### User command

"Hey Siri, log Rs 200 at Zepto"

### Scope

- Add `AppIntent` for quick transaction logging.
- Parse amount + merchant + optional category.
- Save to store with source `manual` or dedicated `voiceIntent` source.

### MVP acceptance

- Works from Siri and Shortcuts app.
- Opens app to confirmation screen after save.

---

## 4) Home screen widget (WidgetKit)

### Widget content

- Today's spend
- Budget remaining (current month)
- Optional tiny sparkline

### Notes

- Requires shared data store strategy (`App Group`) for widget + app access.
- Keep refresh budget low and deterministic.

---

## 5) CAS portfolio import (CAMS/KFintech)

### Goal

Import mutual fund holdings from CAS PDF to show net invested/current value snapshots.

### Scope

- Parse CAS PDF text blocks.
- Extract folio, scheme, units, NAV/date, valuation.
- Build holdings model separate from spend transactions.

### Caution

CAS format variations are substantial. Start with a parser that supports common templates and clear error messaging.

---

## 6) Subscription audit

### Logic

- Detect recurring payments by merchant + amount periodicity.
- Flag active subscriptions and ask if user used them last month.

### UX

- Monthly "Audit subscriptions" card in Insights.
- Actions: Keep, Cancel reminder, Ignore.

---

## 7) Unusual spend alerts

### Detection

- Baseline by category and weekday/week.
- Trigger when current week spend > 3x rolling median (configurable).

### Message example

"You spent 3x your usual on Food this week."

---

## 8) Merchant price history chart

### Value

Shows item-level inflation and basket creep over time.

### UI

- Line chart in merchant detail (e.g., Blinkit).
- Toggle: basket total vs selected item trends.

---

## 9) Month-over-month comparison (easy)

### UI

- Side-by-side current month vs previous month by category.
- Delta value + percent change chips.

### Data

Reuse existing `SpendingAnalyzer` monthly/category outputs.

---

## 10) "What if" calculator (easy)

### Example

"Cut Rs 200/month on Swiggy = Rs 2,400/year saved."

### MVP

- Slider/input for monthly cut amount.
- Annual projection and simple compounding toggle.

---

## Suggested implementation sequence

1. Month-over-month comparison
2. What-if calculator
3. Unusual spend alerts
4. Subscription audit
5. Merchant price history chart
6. Siri Shortcut (App Intents)
7. WidgetKit home widget
8. AI Coach v1 (deterministic)
9. CAS import
10. AA integration track (parallel business/compliance work)

---

## Definition of done template (for each feature)

- Product copy and edge cases finalized
- Data model changes are backward compatible
- Source tagging and dedupe behavior specified
- Unit tests for core logic
- Empty/error/loading UI states included
- Privacy impact reviewed (local-first default)

