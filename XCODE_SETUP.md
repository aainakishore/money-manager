# MoneyLens — Manual Xcode Setup Guide (Do This On Your Personal Laptop)

This document lists every manual, Xcode-only step needed to finish MoneyLens features once you have full Xcode installed. It is written in phases — complete them in order. Each phase is self-contained so you can stop and resume.

**Audited against the current repo state on 2026-07-27.** Where something is already wired in code, it's marked ✅ so you don't redo it.

---

## Phase 1 — Prerequisites & Opening the Project

### 1.1 Requirements

- macOS with full Xcode installed (not just Command Line Tools).
- Recommended: Xcode 16+ (project targets iOS 17, Swift tools 6.0).
- A free or paid Apple Developer account (free works for personal device testing).
- Your iPhone + USB cable (for real-device testing — required for Siri/Shortcuts/Widgets, which don't work in Simulator).

### 1.2 Verify Xcode is active

```zsh
xcode-select -p
xcodebuild -version
```

Expected: path ends in `Xcode.app/Contents/Developer`, and a version prints. If not:

```zsh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

(If you don't have sudo on this machine, use `DEVELOPER_DIR` env var per-command instead — see `DEPLOY.md`.)

### 1.3 Open the project

```zsh
cd "/path/to/money-manager"
open MoneyLens.xcodeproj
```

### 1.4 Set your signing team (required before any device build)

1. Click the blue **MoneyLens** project icon in the Navigator (top-left).
2. Select the **MoneyLens** target.
3. Go to **Signing & Capabilities**.
4. Under **Team**, choose your Apple ID (Add Account if not listed).
5. Change **Bundle Identifier** from `com.moneylens.prototype` to something unique, e.g. `com.yourname.moneylens`.
   - Current value confirmed in project file: `PRODUCT_BUNDLE_IDENTIFIER = com.moneylens.prototype;` (appears twice — Debug/Release configs). Xcode updates both when you edit it in the UI.
6. Xcode should show ✅ "Provisioning profile created" automatically (Automatic signing is already set — `CODE_SIGN_STYLE = Automatic;` confirmed in project file).

### 1.5 First build sanity check

Simulator build (fast, no signing needed for this one):

```zsh
xcodebuild -project "MoneyLens.xcodeproj" -scheme "MoneyLens" \
  -destination 'generic/platform=iOS Simulator' build | cat
```

Or just press **⌘R** in Xcode with an iPhone Simulator selected as the run destination.

Also run the cross-platform core checks (works without full Xcode too, but good to confirm here):

```zsh
swift test
swift run MoneyLensChecks
```

`swift test` needs the `XCTest` module, which is only available with full Xcode's toolchain — if it still fails here, your `DEVELOPER_DIR`/toolchain isn't fully pointed at Xcode yet (redo 1.2).

---

---

## Phase 2 — Already Wired (Verified in Code) — Do NOT Redo

Confirmed by reading the current source and `project.pbxproj`. These need **zero manual Xcode work** — they just need a real device to actually test end-to-end.

| Feature | Status | Evidence |
|---|---|---|
| `moneylens://` URL scheme | ✅ Registered | `project.pbxproj` has `CFBundleURLSchemes = (moneylens, ...)` in both Debug and Release configs |
| URL → Import tab handoff | ✅ Wired | `MoneyLensApp.swift` `.onOpenURL` → `appState.triggerImport(text:)` |
| `AppState.activeTab` ↔ tab index | ✅ Matches | `AppState.triggerImport` sets `activeTab = 2`; `ContentView.swift` has `ImportView().tag(2)` |
| `ImportView` consumes pending SMS text | ✅ Wired | `ImportView.swift` reads `appState.pendingImportText`, calls `appState.clearPending()` |
| `SMSTransactionParser` | ✅ Present | `MoneyLens/Services/SMSTransactionParser.swift` exists and is used by `ImportView` |
| App Lock (Face ID/passcode) | ✅ Wired | `MoneyLensApp.swift` shows `AppLockOverlay` based on `AppLockManager.isLocked`, unlocks on `scenePhase == .active` |
| Encrypted storage (Phase 1: AES-GCM) | ✅ Implemented | `SecureStorageService.swift` uses `CryptoKit.AES.GCM` + Keychain-stored symmetric key |
| Siri / App Intents shortcut | ⚠️ Partially wired — has a bug | See Phase 4 below |
| Family Mode (CloudKit) | ⚠️ Code present, needs entitlement | See Phase 6 below |

### What's left for the SMS/URL-scheme flow

The code side is done. The only remaining step is **on your iPhone**, not in Xcode:

1. Build to a real device (see Phase 1.4 signing).
2. Open the **Shortcuts** app on the iPhone.
3. Create a Personal Automation: **Message → Message Contains → "debited"**.
4. Actions: **Get Details of Messages (Body)** → **URL Encode** → **Open URLs**: `moneylens://import?text=[encoded text]`.
5. Turn off **"Ask Before Running"**.

Full walkthrough with screenshspec-level detail is already in `MoneyLens_SMS_AutoDetect.md` (Step 7 onward) — no need to duplicate it here, just follow that section on your iPhone once the app is installed.

### Quick device test after signing

```zsh
xcrun simctl openurl booted "moneylens://import?text=Rs.612%20debited%20to%20Swiggy"
```

(Simulator-only smoke test — real SMS automation requires a physical device since Simulator has no Messages app tied to a real number.)

---

---

## Phase 3 — WidgetKit Home Screen Widget

**⚠️ Correction to `MoneyLens_Future_Roadmap.md`:** that doc says "Widget extension target creation... code provided" and the workspace listing referenced `docs/WidgetKit_Setup.md`. I checked — **that file does not exist in the repo.** There is no widget code anywhere yet. This phase writes it from scratch.

### 3.1 Why this needs an App Group

Widgets run in a separate process from the main app and cannot read `SpendingStore`'s `~/Documents/moneylens_transactions.json` (confirmed at `MoneyLens/Services/SpendingStore.swift:82-85` — it's in the app's private sandbox). The widget needs its own tiny shared snapshot, written by the main app into a shared **App Group** container.

### 3.2 Create the shared data bridge (do this first, in the main app target)

Create `MoneyLens/Services/WidgetDataBridge.swift`:

```swift
// MoneyLens/Services/WidgetDataBridge.swift
import Foundation

/// Writes a tiny summary snapshot into the shared App Group container so the
/// widget extension (a separate process) can read it. Call `sync(from:)`
/// whenever SpendingStore's transactions change.
enum WidgetDataBridge {
    // Must match the App Group ID you create in Xcode (Phase 3.4).
    static let appGroupID = "group.com.moneylens.shared"

    struct Snapshot: Codable {
        var todaySpend: Decimal
        var monthSpend: Decimal
        var monthBudget: Decimal?
        var lastUpdated: Date
    }

    private static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    private static var snapshotURL: URL? {
        containerURL?.appendingPathComponent("widget_snapshot.json")
    }

    /// Call this from SpendingStore after any transaction mutation.
    static func sync(transactions: [SpendTransaction], monthBudgetTotal: Decimal?) {
        guard let url = snapshotURL else { return } // App Group not configured yet — no-op, not a crash.

        let calendar = Calendar.current
        let now = Date()
        let today = transactions.filter { calendar.isDateInToday($0.date) }
        let thisMonth = transactions.filter {
            calendar.isDate($0.date, equalTo: now, toGranularity: .month)
        }

        let snapshot = Snapshot(
            todaySpend: today.reduce(0) { $0 + $1.amount },
            monthSpend: thisMonth.reduce(0) { $0 + $1.amount },
            monthBudget: monthBudgetTotal,
            lastUpdated: now
        )

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: url, options: .atomic)
    }

    /// Called from inside the widget extension target.
    static func readSnapshot() -> Snapshot? {
        guard let url = snapshotURL, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }
}
```

### 3.3 Call the bridge from `SpendingStore`

Open `MoneyLens/Services/SpendingStore.swift`, find `func add(_ transaction: SpendTransaction)` (line 505) and the `didSet { save() }` on `transactions` (line ~18). Add a sync call after saves:

```swift
// MoneyLens/Services/SpendingStore.swift
// ...existing code...
    @Published private(set) var transactions: [SpendTransaction] {
        didSet {
            save()
            syncWidgetSnapshot()   // ← ADD
        }
    }
// ...existing code...
    private func syncWidgetSnapshot() {   // ← ADD this method anywhere in the class
        let monthBudget = categoryBudgets.values.reduce(0, +)
        WidgetDataBridge.sync(transactions: transactions, monthBudgetTotal: monthBudget > 0 ? monthBudget : nil)
    }
// ...existing code...
```

Also call `syncWidgetSnapshot()` once at the end of `init()` so the widget has data immediately after install, before the first transaction is added.

### 3.4 Create the App Group capability (Xcode UI — do this for BOTH targets you'll have: MoneyLens app + the widget extension you create in 3.5)

1. Select the **MoneyLens** target → **Signing & Capabilities**.
2. Click **+ Capability** → double-click **App Groups**.
3. Click **+** under App Groups, enter: `group.com.moneylens.shared` (must match `WidgetDataBridge.appGroupID` exactly).
4. Xcode creates a `MoneyLens.entitlements` file automatically and links it in Build Settings.

You'll repeat step 1-3 for the widget extension target once it exists (3.5 makes it).

### 3.5 Create the Widget Extension target

1. **File → New → Target…**
2. Choose **Widget Extension** (under iOS).
3. Name it `MoneyLensWidget`.
4. **Uncheck** "Include Live Activity" unless you want it later.
5. When prompted "Activate scheme?", click **Activate**.
6. Xcode creates a `MoneyLensWidget/` folder with `MoneyLensWidget.swift` (Provider + Widget struct) and `MoneyLensWidgetBundle.swift`.
7. Go to the new **MoneyLensWidget** target → **Signing & Capabilities** → add the same **App Groups** capability → check the same `group.com.moneylens.shared` group (create-once, reuse across targets).

### 3.6 Replace the generated widget code

Xcode's template file is `MoneyLensWidget/MoneyLensWidget.swift`. Replace its contents with:

```swift
// MoneyLensWidget/MoneyLensWidget.swift
import WidgetKit
import SwiftUI

struct SpendEntry: TimelineEntry {
    let date: Date
    let todaySpend: Decimal
    let monthSpend: Decimal
    let monthBudget: Decimal?
}

struct SpendProvider: TimelineProvider {
    func placeholder(in context: Context) -> SpendEntry {
        SpendEntry(date: Date(), todaySpend: 0, monthSpend: 0, monthBudget: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SpendEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SpendEntry>) -> Void) {
        let entry = makeEntry()
        // Refresh every 30 minutes — matches the roadmap's "keep refresh budget low" guidance.
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func makeEntry() -> SpendEntry {
        guard let snapshot = WidgetDataBridge.readSnapshot() else {
            return SpendEntry(date: Date(), todaySpend: 0, monthSpend: 0, monthBudget: nil)
        }
        return SpendEntry(
            date: snapshot.lastUpdated,
            todaySpend: snapshot.todaySpend,
            monthSpend: snapshot.monthSpend,
            monthBudget: snapshot.monthBudget
        )
    }
}

struct MoneyLensWidgetView: View {
    var entry: SpendEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("TODAY")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(entry.todaySpend, format: .currency(code: "INR").precision(.fractionLength(0)))
                .font(.system(size: 20, weight: .bold))

            Spacer(minLength: 2)

            if let budget = entry.monthBudget, budget > 0 {
                let remaining = max(0, budget - entry.monthSpend)
                Text("₹\(remaining) left this month")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            } else {
                Text("This month: \(entry.monthSpend, format: .currency(code: "INR").precision(.fractionLength(0)))")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct MoneyLensWidget: Widget {
    let kind = "MoneyLensWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendProvider()) { entry in
            MoneyLensWidgetView(entry: entry)
        }
        .configurationDisplayName("MoneyLens")
        .description("Today's spend and budget left this month.")
        .supportedFamilies([.systemSmall])
    }
}
```

### 3.7 Share `WidgetDataBridge.swift` and `SpendTransaction`/`SpendCategory` with the widget target

The widget target needs to read the same `Snapshot` type — but you don't need to share the full domain model, since `WidgetDataBridge.Snapshot` only uses `Decimal` and `Date`. So:

1. Select `WidgetDataBridge.swift` in the Navigator.
2. Open the **File Inspector** (right panel, ⌥⌘1).
3. Under **Target Membership**, check **both** `MoneyLens` and `MoneyLensWidget`.

That's the only file the widget needs — it only calls `WidgetDataBridge.readSnapshot()`.

### 3.8 Build and test

```zsh
xcodebuild -project "MoneyLens.xcodeproj" -scheme "MoneyLensWidgetExtension" \
  -destination 'generic/platform=iOS Simulator' build | cat
```

Then run the main **MoneyLens** scheme on Simulator/device, add a transaction, then long-press the home screen → **+** → search "MoneyLens" → add the widget. It should show live data within ~30 min (or immediately if you force a timeline reload by re-adding the widget).

---

---

## Phase 4 — Siri / App Intents: Fix a Real Bug + Test on Device

### 4.1 The bug (confirmed by reading the code)

`MoneyLens/App/QuickLogAppIntent.swift` line 37:

```swift
SpendingStore().add(transaction)
```

`SpendingStore.init()` reloads from `~/Documents/moneylens_transactions.json` (confirmed at `SpendingStore.swift:164` + `loadFromDisk()`), so **the data does get saved to disk correctly**. But this creates a **second, disconnected `SpendingStore` instance** that nothing observes.

**Practical effect:** if you say "Hey Siri, log Rs 200 at Zepto" while MoneyLens is already open in the foreground, the transaction is saved, but the Dashboard/Orders screens **won't refresh live** — you'd need to relaunch the app to see it. This is a real bug worth fixing before you rely on the shortcut day-to-day.

### 4.2 The fix — shared singleton

Open `MoneyLens/Services/SpendingStore.swift` and add a shared instance:

```swift
// MoneyLens/Services/SpendingStore.swift
final class SpendingStore: ObservableObject {
    // ← ADD near the top of the class
    static let shared = SpendingStore()

    // ...existing code...
```

Then update `MoneyLensApp.swift` to use it instead of creating its own:

```swift
// MoneyLens/App/MoneyLensApp.swift
struct MoneyLensApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = SpendingStore.shared   // ← CHANGE from SpendingStore()
    // ...existing code...
```

And fix the Intent:

```swift
// MoneyLens/App/QuickLogAppIntent.swift
// ...existing code...
        SpendingStore.shared.add(transaction)   // ← CHANGE from SpendingStore()
// ...existing code...
```

Now both the app UI and the Siri intent observe/mutate the same object — live UI updates work correctly whether the app is foregrounded or the intent runs standalone.

### 4.3 Testing Siri/Shortcuts (must be a real device — Simulator can't run Siri)

1. Build to your iPhone (see Phase 1.4 for signing).
2. Say: **"Hey Siri, log spend in MoneyLens"** (matches the phrase template in `MoneyLensAppShortcuts`).
3. Siri should prompt for amount + merchant, or you can say it inline once you've used it a few times (e.g. "Log Rs 200 at Zepto in MoneyLens" — iOS learns parameter phrasing over repeated use).
4. Confirm the transaction appears immediately in the Dashboard/Orders tab **without relaunching** (this is the fix from 4.2 working).

### 4.4 Optional: verify in Shortcuts app directly

1. Open **Shortcuts** app → **+** → search "Log Spend" (MoneyLens action).
2. Add it to a new shortcut, fill in test amount/merchant, tap ▶ Run.
3. Same live-update check as 4.3.

---

## Phase 5 — Broker Live API Integration (Kite / Groww / INDmoney)

### 5.1 What's already wired (no Xcode work needed here)

- `MoneyLens/Services/BrokerConnectorService.swift` defines `BrokerConnector` protocol + `MockBrokerConnector` + `BrokerConnectorRegistry`.
- `SpendingStore.importHoldingsFromBroker(provider:)` (line 416) already calls the registry, converts DTOs to `PortfolioHolding`, records consent + audit log.
- `MoneyLens/Views/SecurityCenterView.swift` (line 129) already calls `store.importHoldingsFromBroker(provider:)` from a UI button.

**This means the entire app-side plumbing is done.** The only missing piece is a **real implementation of `BrokerConnector`** per provider — today `BrokerConnectorRegistry.connector(for:)` always returns `MockBrokerConnector` (line 76).

### 5.2 What you actually need (external, not code)

Each broker requires developer registration **before** you write a real connector:

| Broker | Where to register | Typical requirements |
|---|---|---|
| Zerodha Kite | https://kite.trade/connect/login (Kite Connect API) | Developer account, app registration, paid API subscription (verify current pricing), redirect URL for OAuth |
| Groww | No public API program confirmed as of this writing — verify current status before building | May require partnership discussion |
| INDmoney | No public retail API program confirmed — verify current status | May require partnership discussion |

**Action for you:** Start with **Kite Connect** since it has the most mature public API. Register an app, get `api_key` + `api_secret`.

### 5.3 Store credentials securely (reuse existing Keychain pattern)

Do **not** hardcode `api_key`/`api_secret` in source. Follow the same pattern as `SecureStorageService.swift` already uses for the encryption key — store OAuth tokens in Keychain, not `UserDefaults`.

Add a new file `MoneyLens/Services/KiteConnector.swift` (real implementation, replacing mock for Kite only — leave Groww/INDmoney mocked until their APIs are confirmed available):

```swift
// MoneyLens/Services/KiteConnector.swift
import Foundation

/// Real Zerodha Kite Connect implementation. Requires an api_key from
/// https://kite.trade and a valid access_token obtained via the OAuth login flow
/// (Kite's 3-legged login — this file assumes you already have a stored access_token;
/// implementing the login WebView is a separate, larger task — see 5.4).
public struct KiteConnector: BrokerConnector {
    public let provider: BrokerProvider = .kite
    private let apiKey: String
    private let accessToken: String

    public init(apiKey: String, accessToken: String) {
        self.apiKey = apiKey
        self.accessToken = accessToken
    }

    public func fetchHoldings() async throws -> [BrokerHoldingDTO] {
        var request = URLRequest(url: URL(string: "https://api.kite.trade/portfolio/holdings")!)
        request.setValue("token \(apiKey):\(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("3", forHTTPHeaderField: "X-Kite-Version")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        struct KiteResponse: Codable {
            struct Holding: Codable {
                let tradingsymbol: String
                let quantity: Double
                let averagePrice: Double
                let lastPrice: Double
                let sector: String?

                enum CodingKeys: String, CodingKey {
                    case tradingsymbol, quantity
                    case averagePrice = "average_price"
                    case lastPrice = "last_price"
                    case sector
                }
            }
            let data: [Holding]
        }

        let decoded = try JSONDecoder().decode(KiteResponse.self, from: data)
        return decoded.data.map {
            BrokerHoldingDTO(
                name: $0.tradingsymbol,
                symbol: $0.tradingsymbol,
                units: Decimal($0.quantity),
                avgCost: Decimal($0.averagePrice),
                lastPrice: Decimal($0.lastPrice),
                kind: .stock,
                sector: $0.sector
            )
        }
    }
}
```

Then update the registry to use it when a token is present:

```swift
// MoneyLens/Services/BrokerConnectorService.swift
public struct BrokerConnectorRegistry {
    public init() {}

    public func connector(for provider: BrokerProvider) -> BrokerConnector {
        switch provider {
        case .kite:
            if let apiKey = KeychainCredentialStore.read(key: "kite_api_key"),
               let token = KeychainCredentialStore.read(key: "kite_access_token") {
                return KiteConnector(apiKey: apiKey, accessToken: token)
            }
            return MockBrokerConnector(provider: provider)
        case .groww, .indmoney:
            // No confirmed public API as of this writing — stay mocked until verified.
            return MockBrokerConnector(provider: provider)
        }
    }
}
```

(`KeychainCredentialStore` is a small helper you'd add — the pattern already exists in `SecureStorageService.swift`'s `readKeyData()`/`saveKeyData()`; copy that Keychain query shape for a generic key/value read/write.)

### 5.4 The OAuth login flow (the actual hard part — not yet built anywhere)

Kite Connect uses a 3-legged OAuth flow:
1. Open `https://kite.zerodha.com/connect/login?api_key=...` in a `SFSafariViewController` or `ASWebAuthenticationSession`.
2. User logs in, Zerodha redirects to your registered redirect URL with a `request_token`.
3. Exchange `request_token` + `api_secret` (SHA-256 checksum) for an `access_token` via `POST https://api.kite.trade/session/token`.
4. Store `access_token` in Keychain (expires daily — Kite tokens are valid until 6am IST next day, so you'll need to re-auth daily).

This is genuinely non-trivial (a full login UI + checksum + token refresh flow) — budget a few focused hours. It's a good candidate for a follow-up implementation session once you're on your laptop with Xcode, since it needs `ASWebAuthenticationSession` (needs a real device or simulator with network access to test against Zerodha's real login).

### 5.5 What to leave mocked for now

Groww and INDmoney don't have confirmed public retail APIs — verify current status on their developer pages before investing time. Leave `MockBrokerConnector` for both; the UI/data pipeline already treats all three providers identically, so swapping in a real connector later is a one-file change per provider.

---

## Phase 6 — Family Mode: CloudKit Container Setup (Hard Blocker, Not Just Missing Feature)

### 6.1 The actual problem

`MoneyLens/Services/FamilyShareService.swift` uses `CKContainer.default().privateCloudDatabase` (line 23). I checked `project.pbxproj` for any iCloud/CloudKit entitlement — **there is none.** This means:

- The code **compiles fine** (CloudKit is a system framework, no import errors).
- But at **runtime**, `CKContainer.default()` will throw/fail because the app has no iCloud capability or container ID configured. `FamilyModeView` will show an error when the user taps "Share my summary" or "Refresh".

This is worth fixing before you demo Family Mode — right now it looks wired but silently fails.

### 6.2 Add the iCloud capability (Xcode UI)

1. Select **MoneyLens** target → **Signing & Capabilities**.
2. Click **+ Capability** → double-click **iCloud**.
3. Check **CloudKit** (not just iCloud Documents/Key-Value storage — you specifically need CloudKit).
4. Under **Containers**, click **+** and either:
   - Let Xcode auto-generate one (`iCloud.com.yourname.moneylens`, matching your bundle ID from Phase 1.4), or
   - Type a custom container ID.
5. Xcode adds this to `MoneyLens.entitlements` automatically.

### 6.3 Match the container ID in code (only if you used a custom container)

`CKContainer.default()` automatically uses the **first** container listed in your entitlements, so if you only add one container in step 6.2, no code change is needed. If you add multiple containers, be explicit:

```swift
// MoneyLens/Services/FamilyShareService.swift
// ...existing code...
    private let database = CKContainer(identifier: "iCloud.com.yourname.moneylens").privateCloudDatabase
// ...existing code...
```

### 6.4 First-run CloudKit schema creation

CloudKit record types are created lazily — the first successful `save()` call defines the `FamilyHouseholdSummary` record type schema in the **Development** environment automatically. Steps:

1. Build to a real device or Simulator signed into an iCloud account (**Settings → [Your Name]** must show a signed-in account).
2. Open MoneyLens → **Family Mode** tab → enter a Household ID + your alias → tap **Share my summary**.
3. If successful, no error shows. If it fails, check the Xcode console for the specific `CKError` — most likely causes at this stage:
   - Simulator/device not signed into iCloud.
   - Entitlement container ID mismatch.

### 6.5 Promote schema to Production (only needed before public App Store release)

CloudKit schemas created in Development don't automatically exist in Production. Before shipping:

1. Go to https://icloud.developer.apple.com/dashboard/ → select your container.
2. Go to **Schema** → **Deploy Schema to Production**.
3. Review the `FamilyHouseholdSummary` record type fields, confirm, deploy.

This is a one-time step per app release cycle when you add new CloudKit record types.

### 6.6 Testing with two accounts (to verify actual "family" sharing works)

`FamilyShareService.fetchSummaries(householdID:)` queries the **private** database, filtered by a shared `householdID` string typed manually by each family member (confirmed at `FamilyModeView.swift` — `householdID`/`memberAlias` are plain `@AppStorage` text fields, not real CloudKit sharing/zones).

**Important limitation to know about:** because this uses `privateCloudDatabase` (not a `CKShare`/shared zone), **each user's data stays in their own private database** — there's no actual cross-account sharing happening yet, just a matching `householdID` string convention. If two different Apple IDs both save with the same `householdID`, they will **not** see each other's data, because private databases are isolated per iCloud account.

**To make this a real "family" feature**, you'd need either:
- `CKContainer.default().publicCloudDatabase` (simpler, but summaries become world-readable to anyone who knows the container — acceptable here since only aggregates are stored, no raw transactions), or
- Proper `CKShare` + shared zones (more correct, more complex).

**Recommended minimal fix** — switch to public database since only non-sensitive aggregates are stored (the code comment even says "Only aggregates are uploaded — never raw transactions or items"):

```swift
// MoneyLens/Services/FamilyShareService.swift
// ...existing code...
    private let database = CKContainer.default().publicCloudDatabase   // ← CHANGE from privateCloudDatabase
// ...existing code...
```

Do this **after** Phase 6.2-6.4 above, then retest with two different Apple IDs/devices sharing the same Household ID to confirm cross-account visibility actually works.

---

## Phase 7 — Account Aggregator (AA): What Xcode Can't Fix

### 7.1 Current state (confirmed in code)

`MoneyLens/Views/SourcesView.swift` line 65 shows an **"Account Aggregator (AA)" label with status text only** — no functional integration. This matches what `MoneyLens_AA_Integration.md` describes as a "pre-integration state."

### 7.2 Why this can't be finished with Xcode alone

AA integration requires, in order:
1. **FIU (Financial Information User) registration** with an AA ecosystem partner — this is a regulatory/business process through Sahamati, not a coding task.
2. Choosing an **AA partner SDK** (e.g. Setu, Finvu, CAMS Finserv, OneMoney) — each has different SDK integration docs once you're approved.
3. Legal/compliance review for handling financial data under RBI's AA framework.

**This is genuinely weeks of external process**, not something to attempt in a coding session. Treat it as a parallel business track — don't block your other feature work on it.

### 7.3 What you *can* do in Xcode now (prep work only)

Add a clearer "Coming Soon" state so the UI doesn't imply it's functional:

```swift
// MoneyLens/Views/SourcesView.swift
// ...existing code...
                        Label("Account Aggregator (AA)", systemImage: "building.columns.fill")
                        // ← ADD a clear status badge if not already present:
                        Text("Coming soon — pending FIU registration")
                            .font(.system(size: 10))
                            .foregroundStyle(MoneyLensTheme.mutedText)
// ...existing code...
```

Once you pick an AA partner and get SDK access, implement an `AABankFeedConnector`-style type (same pattern as Phase 5's `KiteConnector`) and wire it into `SpendingStore` similarly to `importHoldingsFromBroker`.

---

## Phase 8 — Final Checklist (Run This After All Phases)

```zsh
cd "/path/to/money-manager"

# Core Swift package checks (works even without Xcode UI, needs full toolchain)
swift test
swift run MoneyLensChecks

# Full app build
xcodebuild -project "MoneyLens.xcodeproj" -scheme "MoneyLens" \
  -destination 'generic/platform=iOS Simulator' build | cat

# Widget extension build (only after Phase 3)
xcodebuild -project "MoneyLens.xcodeproj" -scheme "MoneyLensWidgetExtension" \
  -destination 'generic/platform=iOS Simulator' build | cat
```

### Manual on-device verification checklist

- [ ] App launches, Face ID/passcode lock works (Phase 1-2, already wired).
- [ ] `moneylens://import?text=...` deep link opens Import tab with pre-filled text (Phase 2).
- [ ] iOS Shortcuts automation logs a real SMS-triggered import (Phase 2, on-iPhone setup).
- [ ] Home screen widget shows today/month spend and updates after a new transaction (Phase 3).
- [ ] "Hey Siri, log spend in MoneyLens" updates the UI live without relaunch (Phase 4 fix).
- [ ] Security Center → broker import button pulls mock Kite/Groww/INDmoney holdings without crashing (Phase 5, pre-live-API baseline).
- [ ] Family Mode → Share/Refresh completes without a CloudKit error (Phase 6).
- [ ] Sources tab clearly marks AA as not-yet-functional (Phase 7).

### Order of priority if short on time

1. **Phase 1 + 4** (signing + Siri bug fix) — highest value, smallest effort.
2. **Phase 6** (CloudKit fix) — currently silently broken, worth fixing even if you don't use Family Mode yet.
3. **Phase 3** (Widget) — most visible new feature, moderate effort.
4. **Phase 5** (Broker live API) — largest effort, has an external dependency (Kite Connect subscription) — do this last or skip until you actually need live data.
5. **Phase 7** (AA) — not a coding task right now, just track it separately.

---

*Generated by auditing the actual repo state on 2026-07-27 — every "already wired" claim above was verified by reading the source files and `project.pbxproj` directly, not assumed from docs.*

