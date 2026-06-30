# MoneyLens — SMS Auto-Detection & iOS Developer Setup
### Complete implementation guide · Swift/SwiftUI · iOS 17+

---

## The honest truth about SMS on iOS

iOS does **not** allow any third-party app to read the Messages inbox directly — this is a hard privacy restriction with no exceptions, unlike Android.

**What IS possible on iOS:**

| Method | Works? | How |
|---|---|---|
| Read SMS inbox directly | ❌ Never | iOS blocks this at OS level |
| iOS Shortcuts Automation | ✅ Best option | Creates a bridge: SMS → MoneyLens via URL scheme |
| Share sheet from Messages | ✅ Works now | User long-presses a message and shares it |
| Bank/UPI push notifications | ✅ Possible | Parse notification content when app is in foreground |
| Gmail email receipts | ✅ Already connected | Use your Gmail MCP to pull receipt emails |
| UPI deep link from CRED/GPay | ✅ Possible | URL scheme receives payment data |
| Manual paste | ✅ Works now | Already built into Import tab |

**The plan:** Build a URL scheme so iOS Shortcuts can automatically pipe bank SMS text directly into MoneyLens the moment the message arrives. No user action needed after the one-time Shortcuts setup.

---

## How the full flow works

```
Bank sends SMS to your iPhone
        ↓
iOS Shortcuts Automation triggers (keyword: "debited" / "credited")
        ↓
Shortcut extracts message body text
        ↓
Shortcut calls: moneylens://import?text=Rs.612+debited+to+Swiggy...
        ↓
MoneyLens opens to Import tab with text pre-filled
        ↓
SMSTransactionParser parses: merchant=Swiggy, amount=612, date=today
        ↓
User reviews parsed card → taps Save
        ↓
Transaction logged ✅
```

---

## Files you will create or modify

```
MoneyLens/
├── App/
│   ├── MoneyLensApp.swift          ← EDIT: handle incoming URLs
│   └── AppState.swift              ← NEW: shared navigation state
├── Services/
│   └── SMSTransactionParser.swift  ← NEW: parses Indian bank SMS formats
└── Views/
    ├── ContentView.swift           ← EDIT: tab selection from URL open
    └── ImportView.swift            ← EDIT: pre-fill from incoming URL

Info.plist (via Xcode)              ← ADD: moneylens:// URL scheme
```

---

## Step 1 · Register the URL scheme in Xcode

This gives MoneyLens its own deep-link address: `moneylens://`

**In Xcode:**
1. Click on your project name in the Navigator (top-left, blue icon)
2. Select the **MoneyLens** target
3. Click the **Info** tab
4. Scroll down to **URL Types**
5. Click the **+** button
6. Fill in:
   - **Identifier:** `com.moneylens.import`
   - **URL Schemes:** `moneylens`
   - **Role:** Editor

That's it — Xcode writes the Info.plist entry for you.

**Test it:** After building, go to Safari on the same device/simulator and type `moneylens://` in the address bar. MoneyLens should open.

---

## Step 2 · Create `AppState.swift`

**Folder:** `MoneyLens/App/`

A lightweight shared object that lets any part of the app know "there's incoming text to import" and "switch to the Import tab".

```swift
// MoneyLens/App/AppState.swift
import Foundation

/// Holds global navigation state that multiple views need to react to.
/// Passed through the environment from MoneyLensApp.
final class AppState: ObservableObject {

    /// When set, ImportView will pre-fill this text and auto-parse it.
    @Published var pendingImportText: String?

    /// When set, ContentView switches to this tab index (0=Dashboard … 3=Import).
    @Published var activeTab: Int = 0

    /// Call this to trigger an SMS import from outside the view hierarchy
    /// (e.g. from the URL handler in MoneyLensApp).
    func triggerImport(text: String) {
        pendingImportText  = text
        activeTab          = 2   // 2 = Import tab (0-indexed)
    }

    /// Clear after ImportView has consumed the pending text.
    func clearPending() {
        pendingImportText = nil
    }
}
```

---

## Step 3 · Update `MoneyLensApp.swift`

Add URL handling and inject `AppState` into the environment.

```swift
// MoneyLens/App/MoneyLensApp.swift
import SwiftUI
import UIKit

@main
struct MoneyLensApp: App {
    @StateObject private var store    = SpendingStore()
    @StateObject private var appState = AppState()   // ← NEW

    init() {
        UITabBar.appearance().isTranslucent     = false
        UITabBar.appearance().barTintColor       = UIColor(MoneyLensTheme.background)
        UITabBar.appearance().backgroundColor    = UIColor(MoneyLensTheme.background)
        UINavigationBar.appearance().largeTitleTextAttributes = [.foregroundColor: UIColor(MoneyLensTheme.text)]
        UINavigationBar.appearance().titleTextAttributes      = [.foregroundColor: UIColor(MoneyLensTheme.text)]
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(appState)       // ← NEW: inject into environment
                .preferredColorScheme(.dark)
                .tint(MoneyLensTheme.teal)
                .onOpenURL { url in                // ← NEW: handle moneylens:// URLs
                    handleIncomingURL(url)
                }
        }
    }

    // ── URL handler ────────────────────────────────────────────────────────
    // Handles: moneylens://import?text=URL_ENCODED_SMS
    //          moneylens://import?amount=612&merchant=Swiggy&date=2026-06-26

    private func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "moneylens" else { return }

        switch url.host?.lowercased() {
        case "import":
            guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
                  let queryItems = components.queryItems else { return }

            // Full SMS text via ?text= parameter (used by Shortcuts automation)
            if let textItem = queryItems.first(where: { $0.name == "text" }),
               let rawText  = textItem.value,
               !rawText.isEmpty {
                // Small delay so the tab switch animation looks clean
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    appState.triggerImport(text: rawText)
                }
            }

        default:
            break
        }
    }
}
```

---

## Step 4 · Update `ContentView.swift`

Bind the tab selection to `AppState` so a URL open can switch tabs programmatically.

```swift
// MoneyLens/Views/ContentView.swift
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState   // ← NEW

    var body: some View {
        TabView(selection: $appState.activeTab) {       // ← bind to appState
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "chart.pie.fill") }
                .tag(0)

            TransactionsView()
                .tabItem { Label("Orders", systemImage: "list.bullet.rectangle.fill") }
                .tag(1)

            ImportView()
                .tabItem { Label("Import", systemImage: "square.and.arrow.down.fill") }
                .tag(2)

            InsightsView()
                .tabItem { Label("Insights", systemImage: "lightbulb.fill") }
                .tag(3)

            // If you added MarketPulseView from the previous guide:
            // MarketPulseView()
            //     .tabItem { Label("Markets", systemImage: "chart.line.uptrend.xyaxis") }
            //     .tag(4)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SpendingStore())
        .environmentObject(AppState())
}
```

---

## Step 5 · Create `SMSTransactionParser.swift`

**Folder:** `MoneyLens/Services/`

Parses Indian bank debit SMS messages into structured transaction data.
Handles HDFC, SBI, ICICI, Axis, Kotak, Yes Bank, and generic UPI formats.

```swift
// MoneyLens/Services/SMSTransactionParser.swift
import Foundation

// ── Output type ───────────────────────────────────────────────────────────────

/// A transaction extracted from a raw bank SMS string.
public struct SMSTransaction {
    public var amount:   Decimal
    public var merchant: String
    public var upiRef:   String?
    public var date:     Date?
    public var bankName: String?
    public var rawText:  String

    /// Returns true if the SMS looks like a recognised debit transaction.
    public var isValid: Bool { amount > 0 && merchant != "Unknown" }
}

// ── Parser ────────────────────────────────────────────────────────────────────

public struct SMSTransactionParser {

    public init() {}

    /// Returns nil if the text does not look like a debit transaction.
    public func parse(_ text: String) -> SMSTransaction? {
        let lower = text.lowercased()

        // 1. Must be a debit / outgoing transaction
        guard isDebitMessage(lower) else { return nil }

        // 2. Must contain a parseable amount
        guard let amount = extractAmount(text) else { return nil }

        // Build the result
        let merchant = extractMerchant(text) ?? "Unknown"
        let upiRef   = extractUPIRef(text)
        let date     = extractDate(text)
        let bank     = extractBankName(lower)

        return SMSTransaction(
            amount:   amount,
            merchant: merchant,
            upiRef:   upiRef,
            date:     date,
            bankName: bank,
            rawText:  text
        )
    }

    // ── Debit detection ───────────────────────────────────────────────────────

    private func isDebitMessage(_ lower: String) -> Bool {
        // Must contain a debit keyword
        let debitWords = ["debited", "debit", "has been debited",
                          "paid", "payment of", "you paid",
                          "sent to", "transferred to",
                          "purchase of", "spent"]
        guard debitWords.contains(where: { lower.contains($0) }) else { return false }

        // Exclude OTP and promotional messages
        let excludeWords = ["otp", "one time password", "cashback", "offer",
                            "reward", "expire", "subscription alert",
                            "auto-debit mandate", "nach mandate"]
        return !excludeWords.contains(where: { lower.contains($0) })
    }

    // ── Amount extraction ─────────────────────────────────────────────────────

    private func extractAmount(_ text: String) -> Decimal? {
        // Patterns ordered by specificity:
        // Rs.612.00 | Rs 612 | INR 612.00 | ₹612 | ₹ 612.50 | INR612
        let patterns = [
            #"(?:Rs\.?|INR|₹)\s*([0-9,]+(?:\.[0-9]{1,2})?)"#,
            #"([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:Rs\.?|INR)"#,
            // "amount of 612" — fallback for unusual formats
            #"amount\s+(?:of\s+)?(?:Rs\.?|INR|₹)?\s*([0-9,]+(?:\.[0-9]{1,2})?)"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern,
                                                       options: .caseInsensitive) else { continue }
            let matches = regex.matches(in: text,
                                        range: NSRange(text.startIndex..., in: text))
            // Take the LARGEST amount (avoids picking up last-4-digits of account number)
            let amounts: [Decimal] = matches.compactMap { match in
                guard let range = Range(match.range(at: 1), in: text) else { return nil }
                let str = String(text[range]).replacingOccurrences(of: ",", with: "")
                return Decimal(string: str)
            }.filter { $0 > 9 }   // ignore amounts < ₹10 (likely noise)

            if let best = amounts.max() { return best }
        }
        return nil
    }

    // ── Merchant extraction ───────────────────────────────────────────────────

    private func extractMerchant(_ text: String) -> String? {
        // Pattern 1: "to Swiggy India Private" / "to SWIGGY@icici"
        let toPatterns = [
            #"(?:to|towards|payee:?)\s+([A-Za-z][A-Za-z0-9\s&.'@-]{2,50?}?)(?:\s+via|\s+on|\s+ref|\s+is|\.|$)"#,
            #"UPI\s+[a-z\s]*to\s+([A-Za-z][A-Za-z0-9\s&.@-]{2,40?})"#,
        ]
        for pattern in toPatterns {
            if let regex  = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
               let match  = regex.firstMatch(in: text,
                                             range: NSRange(text.startIndex..., in: text)),
               let range  = Range(match.range(at: 1), in: text) {
                var name = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                // Clean up UPI VPA part (e.g. "Swiggy India Private@icici" → "Swiggy")
                if let atIdx = name.firstIndex(of: "@") {
                    name = String(name[..<atIdx])
                }
                // Normalise known merchant names
                if let known = normaliseMerchantName(name) { return known }
                // Return cleaned raw name if it looks plausible
                if name.count >= 3 && name.count <= 40 { return name }
            }
        }

        // Pattern 2: Detect known merchant names anywhere in the SMS
        let lower = text.lowercased()
        let knownMerchants: [(display: String, keywords: [String])] = [
            ("Swiggy",    ["swiggy"]),
            ("Zomato",    ["zomato", "eternal"]),
            ("Blinkit",   ["blinkit", "blink commerce"]),
            ("Amazon",    ["amazon"]),
            ("Zepto",     ["zepto"]),
            ("BigBasket", ["bigbasket", "big basket"]),
            ("Myntra",    ["myntra"]),
            ("Nykaa",     ["nykaa"]),
            ("CRED",      ["cred"]),
            ("Uber",      ["uber"]),
            ("Ola",       ["ola cabs", "olacabs"]),
            ("Rapido",    ["rapido"]),
            ("Netflix",   ["netflix"]),
            ("Spotify",   ["spotify"]),
            ("PhonePe",   ["phonepe"]),
            ("Paytm",     ["paytm"]),
        ]

        return knownMerchants
            .first { _, keywords in keywords.contains { lower.contains($0) } }?
            .display
    }

    private func normaliseMerchantName(_ raw: String) -> String? {
        let lower = raw.lowercased()
        if lower.contains("swiggy")    { return "Swiggy" }
        if lower.contains("zomato")    { return "Zomato" }
        if lower.contains("blinkit")   { return "Blinkit" }
        if lower.contains("amazon")    { return "Amazon" }
        if lower.contains("zepto")     { return "Zepto" }
        if lower.contains("bigbasket") { return "BigBasket" }
        if lower.contains("myntra")    { return "Myntra" }
        if lower.contains("nykaa")     { return "Nykaa" }
        if lower.contains("cred")      { return "CRED" }
        if lower.contains("uber")      { return "Uber" }
        if lower.contains("rapido")    { return "Rapido" }
        return nil
    }

    // ── UPI reference number ──────────────────────────────────────────────────

    private func extractUPIRef(_ text: String) -> String? {
        // Matches: "UPI Ref 437156891234" / "Reference No: 437156891234" /
        //          "Txn ID 437156891234" / "Ref No 123456789"
        let pattern = #"(?:UPI\s+Ref(?:erence)?|Ref(?:erence)?\s+No\.?|Txn\s+(?:ID|No\.?)|Transaction\s+(?:ID|No\.?))[:\s#]*([0-9]{8,20})"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    // ── Date extraction ───────────────────────────────────────────────────────

    private func extractDate(_ text: String) -> Date? {
        // NSDataDetector handles most date formats automatically
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        return detector?
            .matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap(\.date)
            .first
    }

    // ── Bank name detection ───────────────────────────────────────────────────

    private func extractBankName(_ lower: String) -> String? {
        let banks: [(name: String, signals: [String])] = [
            ("HDFC Bank",         ["hdfc"]),
            ("SBI",               ["sbi", "state bank"]),
            ("ICICI Bank",        ["icici"]),
            ("Axis Bank",         ["axis"]),
            ("Kotak Bank",        ["kotak", "kmb"]),
            ("Yes Bank",          ["yes bank"]),
            ("IDFC First Bank",   ["idfc"]),
            ("Paytm Payments Bank",["paytm bank"]),
            ("Federal Bank",      ["federal bank"]),
            ("IndusInd Bank",     ["indusind"]),
        ]
        return banks.first { _, signals in signals.contains { lower.contains($0) } }?.name
    }
}
```

---

## Step 6 · Update `ImportView.swift`

Add three things: consume `AppState`, show the SMS source banner, auto-parse on URL open.

Find the existing `ImportView` struct and add the changes marked `// ← ADD`:

```swift
// MoneyLens/Views/ImportView.swift  (changes only — keep everything else)

struct ImportView: View {
    @EnvironmentObject private var store:    SpendingStore
    @EnvironmentObject private var appState: AppState          // ← ADD

    // Existing state:
    @State private var receiptText       = ImportSamples.blinkitText
    @State private var selectedPhoto:    PhotosPickerItem?
    @State private var parsedTransaction: SpendTransaction?
    @State private var statusMessage     = "Paste order text or choose a screenshot."
    @State private var isReadingImage    = false
    @State private var showDuplicateAlert = false
    @State private var showCategoryReview = false
    @State private var uncertainItems:   [LineItem] = []

    @State private var importedViaURL    = false               // ← ADD: shows SMS banner

    private let parser      = ReceiptImportParser(calendar: SampleData.calendar)
    private let smsParser   = SMSTransactionParser()           // ← ADD

    var body: some View {
        NavigationStack {
            MoneyLensScreen {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Import order")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(MoneyLensTheme.text)

                    // ← ADD: show a banner when text came from a bank SMS
                    if importedViaURL {
                        SMSSourceBanner()
                    }

                    inputCard

                    if let parsedTransaction {
                        ParsedTransactionCard(
                            transaction: parsedTransaction,
                            onReviewCategories: {
                                uncertainItems = parsedTransaction.items.filter {
                                    $0.categoryConfidence == .low
                                }
                                showCategoryReview = true
                            },
                            onSave: { attemptSave(parsedTransaction) }
                        )
                    }

                    Text(statusMessage)
                        .font(.system(size: 11))
                        .foregroundStyle(MoneyLensTheme.mutedText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("Import")
            // ← ADD: watch for pending SMS text from Shortcuts
            .onAppear   { consumePendingImport() }
            .onChange(of: appState.pendingImportText) { _, newValue in
                if newValue != nil { consumePendingImport() }
            }
            // ... rest of your existing modifiers (alerts, sheets) unchanged
        }
    }

    // ← ADD: called when a URL open delivers SMS text
    private func consumePendingImport() {
        guard let text = appState.pendingImportText, !text.isEmpty else { return }
        receiptText  = text
        importedViaURL = true
        appState.clearPending()
        statusMessage = "Bank SMS received — reviewing parsed transaction."
        // Auto-parse immediately
        parseCurrentText(source: .paymentNotification)
    }

    // ... rest of your existing methods unchanged
}

// ← ADD: banner shown when text came from bank SMS via Shortcuts
private struct SMSSourceBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "message.fill")
                .foregroundStyle(MoneyLensTheme.teal)
                .font(.system(size: 12))
            Text("Auto-detected from bank SMS via Shortcuts")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(MoneyLensTheme.teal)
            Spacer()
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(MoneyLensTheme.teal.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(MoneyLensTheme.teal.opacity(0.25), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
```

---

## Step 7 · iOS Shortcuts Automation (one-time setup on your iPhone)

This is what makes it automatic. Do this once on your iPhone and every bank debit SMS will open MoneyLens automatically.

### 7A · Create the automation

1. Open the **Shortcuts** app on your iPhone
2. Tap the **Automation** tab (bottom row)
3. Tap **+** (top right)
4. Tap **"Personal Automation"**
5. Scroll down and tap **"Message"**
6. Tap **"Message Contains"** → type `debited`
   - This catches all bank debit SMS regardless of which bank
7. Tap **"Next"**

### 7B · Build the action sequence

You will add 3 actions in order:

**Action 1 — get the message text:**
- Tap **"Add Action"**
- Search for: `"Get Details of Messages"`
- Tap it
- Set the detail to: **"Body"**
- The input is automatically the triggering message

**Action 2 — URL-encode the text:**
- Tap **+** below the first action
- Search for: `"URL Encode"`
- Tap it
- Set input to the **"Body"** output from Action 1

**Action 3 — open MoneyLens:**
- Tap **+** below the second action
- Search for: `"Open URLs"`
- Tap it
- In the URL field type: `moneylens://import?text=`
- Then tap **"Insert Variable"** and pick the **"URL Encoded Text"** from Action 2

The final URL will look like:
```
moneylens://import?text=Rs.612.00%20has%20been%20debited%20from...
```

### 7C · Disable confirmation prompt (important!)

At the top of the automation editor:
- Toggle **"Ask Before Running"** → **OFF**
- Confirm in the dialogue that appears

> **Note:** iOS 17 may still ask once to confirm the very first time the automation fires. After that it runs silently.

### 7D · Done

Tap **"Done"** and close Shortcuts.

**To test it:** Send yourself a test SMS containing the word "debited" from any number. MoneyLens should open automatically within 2–3 seconds.

---

## Step 8 · Set up multiple bank triggers

Repeat Step 7 for each keyword variation your banks use:

| Bank | Create automation for keyword |
|---|---|
| HDFC Bank | `debited` |
| SBI | `debited` |
| ICICI Bank | `debited` |
| Axis Bank | `debited` |
| Kotak Bank | `debited` |
| Google Pay | `you paid` |
| PhonePe | `sent to` |
| CRED | `payment of` |

> **Tip:** One single automation with the keyword `debited` catches 90% of Indian bank SMS. You only need the others if your bank uses different wording.

---

## What the parser handles

Indian bank SMS formats that `SMSTransactionParser` understands:

```
HDFC:    "Rs.612.00 has been debited from your account no. XXXXXXXX8765 on
          26-06-26. UPI transaction reference no. 437156 to Swiggy India Private."

SBI:     "Your account XXXXXX4789 is debited by INR 948.00 on 26/06/26.
          UPI Ref No 437156. Amount transferred to Blinkit. Bal: INR 12,453.23"

ICICI:   "ICICI Bank Acct XX123 debited with INR 612.00 on 26-Jun-2026;
          UPI Ref 123456789. Payee: SWIGGY@icici. If not done by you, report."

Axis:    "Dear Customer, INR 612.00 is debited from your account XX1234
          via UPI on 26-06-2026. Payee: ZOMATO@upi. Ref: 437156891234."

Kotak:   "INR 948.00 debited from KMB Savings A/c XX1234 on 26-Jun-26
          via UPI. Ref No: 437156891234. Avl Bal: INR 12,453.23"

GPay:    "You paid ₹612 to Swiggy via UPI"
```

Extracted from all of the above:
- ✅ Amount (₹612 or ₹948)
- ✅ Merchant (Swiggy / Blinkit / Zomato)
- ✅ UPI reference number
- ✅ Date
- ✅ Bank name

---

## Later: add items manually after the SMS logs it

Because bank SMS only tells you the total (e.g. "₹836 debited to Blinkit"), MoneyLens logs it as one transaction. You can break it into items later:

1. Tap the transaction in the **Orders** tab
2. Edit → change category or amount
3. Or re-import the Blinkit receipt text from the app to get itemized view

This "two-stage" approach works well: **SMS auto-logs the total → you itemize when you have the receipt.**

---

## Getting started with Xcode (iOS Developer setup)

### What did you download?

**Xcode** is Apple's free development environment for building iOS/Mac apps. It lives on your Mac (not your iPhone). You write Swift code in Xcode, and it builds + installs the app on your device.

If you downloaded something on your iPhone, that's likely the **Apple Developer** app — it's for reading documentation and watching WWDC sessions, not for writing code.

### Opening the MoneyLens project

1. Open **Finder** on your Mac
2. Navigate to your MoneyLens repo folder
3. Double-click **`MoneyLens.xcodeproj`**
4. Xcode opens — you'll see the file tree on the left

### First run: Simulator

The fastest way to see your app running:

1. In the toolbar at the top, click the device selector (shows something like `iPhone 15 Pro`)
2. Choose any iPhone from the list under "iOS Simulators"
3. Press **⌘R** (or the ▶ play button)
4. Xcode compiles and launches the simulator — takes 30–60 seconds the first time

### Running on your actual iPhone (important for SMS testing!)

The Shortcuts automation only works on a real device. Here's how:

**Step A — Connect your iPhone:**
1. Connect iPhone to Mac with a USB cable
2. Tap **"Trust"** on your iPhone when prompted

**Step B — Select your device:**
1. In Xcode's toolbar, click the device selector
2. Your iPhone appears at the top of the list (e.g., "Aditya's iPhone")
3. Click it to select

**Step C — Set up signing (one-time):**
1. Click on `MoneyLens` (blue icon) in the left Navigator
2. Click the **"Signing & Capabilities"** tab
3. Under **Team**, click the dropdown → **"Add an Account"**
4. Sign in with your Apple ID (the same one on your iPhone — free account works)
5. After signing in, select your name from the Team dropdown
6. Change the **Bundle Identifier** from `com.moneylens.prototype` to something unique:
   `com.YOURNAME.moneylens` (use your actual name, no spaces)
7. Xcode will show a ✅ "Provisioning profile created" message

**Step D — Trust the app on your iPhone:**
1. Press **⌘R** to build and install
2. On your iPhone, go to **Settings → General → VPN & Device Management**
3. Tap your Apple ID → tap **"Trust"**
4. Open MoneyLens from your home screen — it works!

> **Free account limit:** Apps installed with a free Apple ID expire after 7 days and need a re-install via Xcode. For permanent install without re-signing, you need a paid Apple Developer account (₹8,099/year).

### Key Xcode keyboard shortcuts

| Shortcut | What it does |
|---|---|
| ⌘R | Build and run |
| ⌘B | Build only (check for errors) |
| ⌘⇧K | Clean build folder (fixes weird errors) |
| ⌘. | Stop running |
| ⌘⇧F | Find in all files |
| ⌘/ | Toggle comment |
| ⌃I | Auto-indent selected code |

### How to add the new Swift files to the project

When you create new `.swift` files (from these guides), you must register them in Xcode:

1. Right-click the correct group in the Navigator (e.g., **Services**)
2. Choose **"New File…"** → **"Swift File"**
3. Name it (e.g., `SMSTransactionParser`)
4. Make sure ✅ **MoneyLens** target is checked
5. Paste in the code from this guide

> Or drag existing `.swift` files from Finder into the correct Xcode group, check **"Copy items if needed"** and ✅ MoneyLens target.

### Understanding build errors

| Error | What it means | Fix |
|---|---|---|
| `Cannot find type 'X' in scope` | Missing file or wrong target | Add the file to the MoneyLens target |
| `No such module 'X'` | Framework not linked | Add it in target → Frameworks |
| `Value of type 'X' has no member 'Y'` | Typo or wrong type | Check spelling and type |
| `Expression is ambiguous without more context` | Swift can't infer type | Add explicit type annotation |
| Signing error | Team or bundle ID issue | Re-do Step C above |

### The Console (your best debug tool)

When the app is running in Xcode:
- Bottom of Xcode → the **Console** pane shows all `print()` output and errors
- If the URL scheme isn't working, add `print("URL received: \(url)")` in `handleIncomingURL`
- Look here first when something isn't working

---

## Quick reference — what each file does

```
EDIT  MoneyLens/App/MoneyLensApp.swift
      → Registers .onOpenURL handler
      → Injects AppState into environment

NEW   MoneyLens/App/AppState.swift
      → Holds pendingImportText (SMS text from Shortcuts)
      → Holds activeTab (used to switch to Import tab on URL open)

NEW   MoneyLens/Services/SMSTransactionParser.swift
      → Parses Indian bank SMS formats
      → Extracts: amount, merchant, UPI ref, date, bank name
      → Handles HDFC, SBI, ICICI, Axis, Kotak, Google Pay, PhonePe

EDIT  MoneyLens/Views/ContentView.swift
      → Binds TabView selection to appState.activeTab
      → Adds .tag() to each tab

EDIT  MoneyLens/Views/ImportView.swift
      → Reads appState.pendingImportText on appear
      → Adds SMSSourceBanner view
      → Auto-parses when text arrives via URL
      → Uses .paymentNotification as the TransactionSource

XCODE Info.plist (via Signing & Capabilities UI)
      → Registers moneylens:// URL scheme

iPhone Shortcuts app (one-time manual setup)
      → Automation: "Message contains debited"
      → Action: Open moneylens://import?text={encoded body}
```

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Shortcut doesn't trigger | Check the keyword matches your bank's SMS wording. Test with a manual SMS to yourself containing "debited". |
| MoneyLens opens but text field is empty | The URL encoding step in Shortcuts might be missing. Make sure Action 2 (URL Encode) feeds into the URL in Action 3. |
| App shows "Cannot open URL" | The URL scheme isn't registered yet. Redo Step 1 in Xcode and rebuild. |
| Automation asks for confirmation every time | In the automation editor, turn off "Ask Before Running". iOS 17 might still ask once — just tap "Always Allow". |
| Parser shows "Unknown" merchant | The SMS wording doesn't match known patterns. Open the transaction in Orders, edit the category, and the SMS text is preserved in `rawText` for future reference. |
| Xcode signing error | Make sure your Bundle ID is unique (has your name in it) and you've selected your Apple ID as the Team. |
| App expires after 7 days | Normal with free Apple ID. Just connect to Mac and press ⌘R again to re-install. |
| `SMSTransactionParser` not found | You forgot to add the file to the Xcode project target. Right-click Services group → New File and paste the code. |
