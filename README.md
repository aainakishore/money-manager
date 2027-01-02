# MoneyLens

A privacy-conscious personal finance prototype for India: record expenses, extract items from bills and payment messages, analyze spending, and compare your own historical purchase prices. Supports native iPhone/iPad, native Mac (Mac Catalyst), and a browser-based PWA.

**[Open the web app](https://aainakishore.github.io/money-manager/) · [Native build checks](https://github.com/aainakishore/money-manager/actions/workflows/native-regression.yml) · [Web checks](https://github.com/aainakishore/money-manager/actions/workflows/web-regression.yml)**

## Start here: choose your app

| | Native iPhone | Native Mac | Web/PWA |
|---|---|---|---|
| Setup | Xcode + device signing | Xcode + Mac Catalyst | Open website |
| Receipts | Photos, PDF/image Files, pasted text | Finder drag/drop, Files, pasted text | PDF/image upload, pasted text |
| Bank SMS Shortcuts | Yes, local URL handoff | No automatic iPhone SMS feed | No native SMS handoff |
| Category taxonomy | 33 groups / 521 built-in subcategories | Same native catalog | Same built-in catalog |
| Expense data | Local encrypted native storage | Separate local encrypted native storage | Browser localStorage, not encrypted |
| Synchronization | Manual encrypted file exchange | Manual encrypted file exchange | Manual encrypted file exchange |
| UPI handoff | Supported payment-app URL handoff | Review only | No native payment-app integration |

**Recommended:** install the native iPhone app for capture and native Mac app for analysis. Use the PWA if you want to avoid Xcode installation. The apps do not automatically share a database. Keep separate encrypted backups and transfer sync files explicitly.

## 1. Install or update the native iPhone app

Requirements: iPhone running iOS 17 or later, a Mac with full Xcode (16 or newer recommended, and a version supporting your iPhone's installed iOS), Apple Account, and a USB cable for initial pairing. A free Personal Team can be used for development installation, subject to Apple's restrictions.

### On your Mac

For a new checkout:

```sh
git clone https://github.com/aainakishore/money-manager.git
cd money-manager
open MoneyLens.xcodeproj
```

For an existing checkout, first save/commit local changes and export a backup from the installed app if possible:

```sh
git switch main
git pull --ff-only
open MoneyLens.xcodeproj
```

1. In Xcode > Settings > Accounts, add your Apple Account.
2. Select the MoneyLens project, then the MoneyLens target > Signing & Capabilities. Turn on Automatically manage signing and choose your Personal Team or paid development team.
3. Keep the same team and bundle identifier used by your existing installation. The repository default is `com.moneylens.prototype`. If this is your first installation and the identifier is unavailable, choose a unique reverse-DNS identifier. Changing it later creates a different app/data container.
4. Connect the unlocked iPhone. Accept Trust This Computer on the phone if prompted, and confirm pairing in Finder/Xcode.
5. Select the MoneyLens scheme and your physical iPhone in the Xcode destination selector.

### On your iPhone

1. If Xcode asks for Developer Mode, go to Settings > Privacy & Security > Developer Mode, enable it, restart, and confirm after restarting. If the option is missing, pair the device and attempt a build first.
2. Return to Xcode and press Command-R. Wait for installation and launch.
3. If an untrusted developer prompt appears, follow the system's trust instructions (Settings > General > VPN & Device Management when available). Do not trust unknown developer profiles.
4. Open MoneyLens and complete device authentication if prompted.

A free Personal Team's provisioning profile normally expires after seven days. Rebuild/run with Xcode using the same signing identity and bundle identifier; do not uninstall the app just to renew it. For wider distribution use the Apple Developer Program and TestFlight.

Official references: [Developer Mode](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device), [Apple developer account and Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account/).

### If MoneyLens immediately closes on launch

Older builds initialized CloudKit family sharing even without its signing entitlement. The offline build now disables the unfinished family sharing service, so no iCloud capability is required to launch MoneyLens. Do not add CloudKit capabilities or change your signing identity just to fix that crash. Update from main and run again with the same bundle identifier. If a different error remains, launch through Xcode, show the debug console (Shift-Command-Y), and inspect the first error or crash backtrace.

If Git reports deleted Xcode project files, review `git status --short`. Restore only the missing tracked project files (this discards local changes to these two files, so preserve any signing changes you need first):

```sh
git restore --source=HEAD --staged --worktree -- MoneyLens.xcodeproj/project.pbxproj MoneyLens.xcodeproj/project.xcworkspace/contents.xcworkspacedata
```

**Update safety:** do not delete the existing app, change its bundle ID, reset the Keychain or clear browser website data to troubleshoot. Native storage now includes sync revision history, so older app versions may not read the upgraded format. If the original app still opens, export an encrypted backup before upgrading. A transaction-only backup does not include all app settings.

## 2. Set up bank SMS import with iPhone Shortcuts (optional)

This is a local handoff from Apple's Shortcuts app to MoneyLens. MoneyLens cannot read your entire Messages inbox, other apps' private data, or their notifications. There is no bank-login requirement or automatic item-level data from SMS.

### A. Test the native URL first

1. Open the Shortcuts app > Shortcuts > +.
2. Add a **URL** action containing the following fictional example (not a real bank message):

```text
moneylens://import?text=Rs.612%20debited%20to%20Swiggy
```

3. Add **Open URLs**, using the URL action's output.
4. Run it, allow the app-opening prompt if shown, and unlock MoneyLens if necessary.
5. The Import tab should show a review draft for Swiggy and ₹612. Confirm the purchase date, category/subcategory, merchant and paid amount. Discard the fictional draft rather than saving it to your real records.

If this fails, confirm the native app is installed and launches normally. This custom URL scheme is not the GitHub Pages address.

### B. Create the actual message automation

In Shortcuts > Automation:

1. Tap + > Message (on some iOS versions, Create Personal Automation first).
2. Set Sender to your bank's known SMS sender where selectable, and Message Contains to `debited`. If your bank uses another phrase (e.g. `spent`), create a separate tightly scoped automation. Do not use a broad trigger such as `Rs` alone.
3. Choose Run After Confirmation initially (wording varies by iOS). Select New Blank Automation if offered.
4. Add the actions below. In the first action select the incoming message/Shortcut Input magic variable. If it offers message properties, choose the body/content rather than sender or the entire message object. Test with non-sensitive sample text; if your iOS version does not expose the body, use the manual shortcut instead.
5. Add an **If** check: continue only when the text contains the expected debit phrase. Stop This Shortcut for OTP, one-time password, mandate, promotional, credit/refund messages, or unexpected sender/text. Avoid passing account numbers, balances or other sensitive details where you can safely strip them without changing the transaction amount or merchant.
6. Add **URL Encode** (Encode mode) for the filtered message text.
7. Add a **Text** action with `moneylens://import?text=` followed immediately by the **URL Encoded Text** magic variable (do not type the variable's name as literal text).
8. Add a **URL** action using the Text output, then **Open URLs** using that URL.
9. Save the automation. Verify with a known legitimate debit, review before saving, and enable Run Immediately only if available and you are comfortable with the app-opening behavior.

```text
Message from a known bank, containing "debited"
    -> Extract message body
    -> Filter sensitive / irrelevant messages
    -> URL Encode text
    -> Text: moneylens://import?text=[Encoded Text]
    -> URL -> Open URLs
    -> MoneyLens Import -> Review -> Save
```

Keep the URL local: do not add Get Contents of URL, a webhook, cloud logging, clipboard actions or external AI services. URL encoding is not encryption or sender authentication; a custom URL scheme can be invoked by other apps too. Never pass OTPs or credentials. If an automation cannot open the app while the phone is locked, unlock and review manually. This is not a reliable background inbox or an automatic accounting feed; multiple incoming messages can overwrite the single pending import slot. Do not depend on it for every transaction.

**Always confirm the amount.** The current SMS parser uses heuristic currency extraction (including selecting the largest matching amount, which can be a balance rather than a debit; small amounts may not match). A payment message cannot establish the actual receipt's products, and a merchant payment can duplicate an imported invoice. Treat SMS as a draft, not a second expense if you have already recorded the order.

[Apple Shortcuts communication triggers](https://support.apple.com/guide/shortcuts/communication-triggers-apdd711f9dff/ios) · [Shortcuts variables](https://support.apple.com/guide/shortcuts/apdd2b316022/ios).

### C. Manual fallback

Create a shortcut with Ask for Input (Text) -> URL Encode -> Text (same URL template) -> URL -> Open URLs. Paste only relevant, sanitized transaction text when prompted. Alternatively paste an order summary into MoneyLens > Import > Parse text. Do not give third-party shortcuts access to your bank SMS or credentials.

## 3. Install the native Mac application

The same Xcode project supports Mac Catalyst. It is a compiled Mac application with a desktop-specific interface, not an AppKit rewrite or a website wrapper. macOS 14 or later is the target baseline; your Xcode version may require a newer macOS.

1. Update the repository using the commands in section 1.
2. Open MoneyLens.xcodeproj.
3. Choose MoneyLens and **My Mac (Mac Catalyst)** as the run destination (the exact wording may differ by Xcode). Do not select an iPhone simulator or My Mac Designed for iPad.
4. Select your signing team if Xcode requires one. The Catalyst bundle identifier is derived separately from the iPhone identifier.
5. Press Command-R. Authenticate with your Mac credentials if prompted.
6. Use the sidebar for Dashboard, Expenses, Import receipts, Insights, Markets, Coach, Payment review, Portfolio, Bills, Sync & backups and Security.

| Shortcut | Action |
|---|---|
| Cmd+N | New expense |
| Cmd+O | Open PDF/image receipt |
| Cmd+F | Focus search on Expenses |
| Cmd+1 / 2 / 3 / 4 / 5 | Dashboard / Expenses / Import / Insights / Sync |
| Shift+Cmd+L | Lock MoneyLens |

Drag a single receipt from Finder into the Import drop zone. Review the extracted details in the adjacent panel. The dashboard supports month navigation; the Expenses screen supports search, filtering, sorting and editing. The app keeps its own local database. Use the encrypted sync workflow below to bring iPhone records to Mac.

The Mac build is currently a development app, not a signed/notarized download or App Store release. Locking closes unsaved drafts; brief Mac inactivity does not automatically lock the app. See [native Mac notes](NATIVE_MAC.md).

## 4. Use the web app (no Xcode)

Open [MoneyLens web](https://aainakishore.github.io/money-manager/) in your browser.

- iPhone: Safari > Share (or More > Share) > Add to Home Screen; enable Open as Web App if shown.
- Mac: on supported Safari/macOS versions, File > Add to Dock (or Share > Add to Dock). This is the web app, not the Catalyst build.
- Android/other browsers: use the website or the browser's install/add-to-home-screen option if available.

Each browser profile, origin and installed web app can have separate storage. Do not assume your Safari browser data is available in the Dock app or native app. Make a full backup from the installed app before changing profiles or clearing website data. Browser storage is unencrypted, so use a trusted personal device.

On the web, open **Add** to enter expenses, credits and UPI Lite top-ups. Optional item rows support price comparisons. Previously saved receipts and draft entries remain available. Scan and Pay opens a fixed-amount QR once. For other codes enter the amount and tap the payment link. MoneyLens cannot check the payment provider’s final status. Check your UPI app history, including UPI Lite. If the status is unclear, keep the entry pending. After success choose the applicable Lite top-up in History if needed and tap **Confirmed paid**. For a confirmed failure with no debit choose **Failed or never sent**. Request a fresh QR for a time-sensitive ticket. MoneyLens blocks repeat pending attempts and no longer offers a saved payment link.

[Apple: iPhone web apps](https://support.apple.com/guide/iphone/iphea86e5236/ios) · [Apple: Safari web apps on Mac](https://support.apple.com/en-in/104996).

### Match Zepto PDFs to bank messages

1. In **History → Import bank alerts → Paste bank messages**, paste the ICICI debit alerts and save the payments. Skip this step if the payments are already in History.
2. Open **History → Zepto invoices → Choose PDFs**. Select all parts of each order. Use original, text-based Zepto PDFs up to 12 MB each. Screenshots and scans have no supported text layer.
3. Use **Save matches** once for the whole batch. MoneyLens looks for a unique same-day payment within ₹1. For bank imports with a first invoice part or an existing order, it also accepts a payment below the invoice total by up to 2%, capped at ₹20. History shows any difference and keeps the bank amount.
4. If only part of the order is present, **Select same-day payments** lets you explicitly include the proposed partial matches together. Check the listed amounts first. Anything left unmatched waits for additional PDFs or messages.

You can also start with PDFs and choose **Save for later**. Check **Open bank messages after saving** to continue straight to the paste field. Importing alerts attaches unambiguous matches without a second review. Invoices never create a debit. Duplicate invoice numbers are skipped, and manual item lists and split bills stay protected.

PDFs are read on the device. MoneyLens saves the extracted invoice details locally and includes them in full web backups. Keep your original files separately.

### Log the same purchase again

In **History**, tap **Log again** on a completed purchase. The new draft starts with today's date and local time. Change the time, merchant, amount, category or items, then save. This records an expense without sending money. It leaves the previous receipt, bank reference, payment request and split on the original. For UPI Lite purchases choose the correct top-up under **Paid from** so the new entry does not count as a second bank debit.

### Match Amazon India PDFs

Open **History → Amazon invoices → Choose PDFs**. Pick one complete order summary per order, including all orders billed together. MoneyLens reads supported text PDFs, single-page tax invoices with an item table and the single-page image summary layout. The image reader downloads from the app on first use. Each file must be at most 12 MB. The PDF and extracted text are processed on device.

**Save matches** attaches items to a single existing debit when the same-day combination is unique and the total matches to the paise. Order numbers prevent repeat uploads. A partial shipment or a second invoice for the same order needs a consolidated summary. If a match is unclear, select a payment within one day for each order, or leave orders waiting. The selected group must still equal the payment. Automatic grouping considers up to 16 eligible orders per payment. Existing item lists and splits are protected.

With PDFs first, use **Save for later** and import the bank messages. Waiting orders are included in the full encrypted web backup. PDFs alone never add a debit. Keep the original files for any unreadable or unsupported formats.

### Privacy on the web

**More → Security** controls the screen cover on app switching. It starts enabled unless you previously disabled it. Anyone with access to the unlocked browser profile can reveal this screen. The working ledger is stored in browser storage. Use a device lock and keep encrypted backups separate from their passphrases. CSV exports are readable without a password.

### Bank alerts and backup keys

The web app recognises ICICI UPI mandates. A card bill acknowledgement adds no income. When the same paste contains one matching CRED CCBP mandate debit and one card bill acknowledgement for the same date and amount, History counts the debit once and excludes the repayment from spending. Different payment references stay separate.

In **More → Backup & restore**, choose **Generate strong passphrase**, save it separately in a password manager, then confirm and create the encrypted backup. Each generated key is independent. Keep the original passphrase for each file. Enter it under **Restore a backup** to preview the file.

## 5. Native receipt workflow

1. Save an invoice PDF from DMart, Zepto, Blinkit, MilkBasket, Instamart, Amazon, Swiggy, Zomato or another merchant to Files, or take a screenshot.
2. Native: Import > Choose file (PDF/image) or the Photos/OCR button. On Mac, drop one file into Import.
3. For text, paste the order summary and select Parse text.
4. Review merchant, actual purchase date, amount paid, quantity, pack size and actual line total. Confirm the date; resolve warnings for missing fields or unreconciled amounts. Native file imports have a 25 MB file limit and PDF recognition supports up to 40 pages.
5. Choose category and subcategory for the overall expense and individual items. Correct discounts/fees/tax interpretation if needed; receipt evidence is extracted data, not necessarily a verified allocation.
6. Save once. Open Orders/Expenses to edit, search or delete. If a bank SMS and invoice represent the same payment, do not count both as separate expenses.

For manual records: Import > Manual expense, or Mac Cmd+N. Enter merchant, date and actual amount; add item rows if useful.

Retailer parsing uses synthetic regression fixtures and supported text layouts, not guaranteed real-world invoice recognition. A full native Share Extension, direct email import and live bank feed are not implemented. Use Files/Photos/copy-paste today.

## 6. Categories, product history and merchant icons

- The built-in India catalog includes 33 parent categories and 521 subcategories, including kirana, dal, LPG, FASTag, domestic help, puja, medical, IRCTC, rent and society maintenance. Search within the category picker. Native custom subcategories are supported under built-in parents; web additionally supports custom parents.
- For equivalent products sold under different names, set the same **Comparison name** on each item. Example: Amarphal 500 g and Persimmon 250 g can both use Persimmon. Compare compatible kg/L/piece units in Insights. These are your historical prices, not live retailer quotes. No global automatic alias propagation.
- Native merchant icons: open Orders/Expenses > select a transaction > Merchant icon > Choose logo from Photos > review crop > Save icon. Web: Expenses > Merchant icons > choose merchant/photo > Save icon. Icons use a 160px center crop and the normalized merchant name.
- Custom label names on transactions travel with those transactions; the reusable custom category registry and icon images are local only.

Catalog: [India categories](INDIA_CATEGORIES.md) · [Full taxonomy JSON](tests/fixtures/india-taxonomy.json) · [Personalization](PERSONALIZATION.md).

## 7. Sync expenses between iPhone, Mac and browser

This is **manual two-way encrypted file synchronization**, not automatic iCloud/CloudKit sync. Use a strong shared passphrase of at least 12 characters, preferably stored in your password manager.

### Find the sync controls

| Platform | Navigation |
|---|---|
| iPhone | More > Sources, sync & backups (also Insights > Tools) |
| Native Mac | Sidebar > Sync & backups |
| Browser | Expenses > Encrypted sync |

### First transfer: iPhone to Mac

1. On iPhone, open Sources and scroll to **iPhone ↔ Mac file sync**. Enter the shared sync passphrase.
2. Tap Create encrypted sync file > Share sync file; save to Files/iCloud Drive or AirDrop to Mac.
3. On native Mac, open Sync & backups, enter the same passphrase and select Import sync file. On web, open Encrypted sync, choose the .enc file and select Preview import.
4. Review the record count, deletion markers and conflicts. Merge the file if there are no conflicts. For concurrent edits choose which device's version to keep for conflicts; this is a batch-level choice.
5. Verify the expense count and amounts. Export the merged sync file from Mac and import it on iPhone to send any Mac-side changes back. Repeat after meaningful edits.

Use a sync file for both directions; an ordinary transaction backup is a different payload even though both use .enc. Stable transaction UUIDs and revision ancestry protect against stale-file overwrites; deletion markers stop older versions from silently restoring deleted expenses. Independently captured purchases are not automatically deduplicated.

**Scope:** sync includes expenses, line items, categories, subcategory labels, aliases, receipt-level evidence and deletion history. It does not include budgets, portfolios, icons, preferences or all web-only item fields. Web-native transfers require INR, valid confirmed purchase dates, built-in parent IDs and integer pack counts. Reassign web-only custom parents to built-in parents plus custom subcategories before exporting. Fix unsupported values rather than forcing transfer. Browser storage remains unencrypted. See [sync protocol](SYNC_PROTOCOL.md).

## 8. Backups and privacy

**Web and iPhone Home Screen** — Go to **History → Export & restore** or **More → Backup & restore**. Create an encrypted backup with a passphrase of at least 12 characters and save the .mlbackup file to Files, iCloud Drive or a private folder. Store the passphrase separately. Backups are manual snapshots. They cover transactions and revision history, the entry draft, household plan, categories and icons, bills, portfolio, market watchlist, school progress and privacy preference.

To restore, enter the passphrase, choose the .mlbackup file and preview it. Confirming replaces local MoneyLens data, including settings. Back up the destination first. Use encrypted .enc transaction sync for merging across devices. CSV is an unencrypted spreadsheet export and cannot restore the app.

On native iPhone: More > Sources, sync & backups > Transaction backup. On native Mac: Sync & backups > Transaction backup.

1. Enter a strong passphrase (at least 12 characters).
2. Create encrypted backup > Share encrypted backup > save to a location outside the app.
3. Keep the passphrase separately. Test restoring a small backup by previewing before applying.
4. Prefer Merge with existing data; Replace current transactions removes current entries absent from the backup and requires explicit confirmation.
5. Enable legacy import only for a trusted older MoneyLens XOR/plaintext backup, then immediately re-export in the current authenticated format.

Native backups and sync files use AES-256-GCM and PBKDF2-HMAC-SHA256 (600,000 iterations). Native local transactions use encrypted storage backed by the device Keychain. The web encrypted sync export is the portable way to preserve browser expenses, including revisions and tombstones; it is not a complete settings backup. Plain JSON/CSV exports are not encrypted. Do not commit financial records, screenshots, backups, bank messages, passphrases or API keys into GitHub. Do not mistake app lock or encryption for a security audit.

Security: [backup format](SECURE_BACKUP_V2.md). Live broker connectors are disabled until configured; verify holdings imported by earlier mock versions. Market/AI features may make network requests when used, separate from local receipt OCR and encrypted file exchange.

## 9. Developer commands and tests

Requires full Xcode for native compilation and Node.js 20+ for web scripts. Run from the repository root.

```sh
# Only if command line tools point to the wrong Xcode installation:
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer

# Domain regression tests and independent executable checks
swift test
swift run MoneyLensChecks

# Native build checks (unsigned; not installable on physical devices as-is)
xcodebuild -project MoneyLens.xcodeproj -scheme MoneyLens \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build

xcodebuild -project MoneyLens.xcodeproj -scheme MoneyLens \
  -configuration Debug -destination 'generic/platform=macOS,variant=Mac Catalyst' \
  CODE_SIGNING_ALLOWED=NO build

# Web
node --check web/app.js
npm test
npm run build
npm run preview
```

The preview script prints the local address (normally http://127.0.0.1:4173). A local preview has separate browser storage from GitHub Pages.

Test URL import on a running iPhone simulator:

```sh
xcrun simctl openurl booted 'moneylens://import?text=Rs.612%20debited%20to%20Swiggy'
```

The [PR 8 native CI run](https://github.com/aainakishore/money-manager/actions/runs/46304483593) passed both native build jobs after the conditional SwiftUI correction. The [web regression run](https://github.com/aainakishore/money-manager/actions/runs/46304483676) also passed. Check the latest Actions runs after new commits. Native CI also installs and launches MoneyLens in an iPhone simulator and checks that it survives startup. This smoke check does not replace physical-device testing.

### Expense save errors

An expense may be saved without individual line items. If saving fails, the Import screen now shows the specific persistence error instead of assuming device storage is full. Keep the same signing team and bundle identifier; the Keychain encryption key is not reset or deleted by updates. If an existing encrypted file cannot be opened, writes are blocked to protect it. Do not uninstall or clear app data. The simulator smoke test also saves an unitemized ₹500 expense, reloads it from encrypted storage, deletes it and verifies the deletion persists.

## 10. Before relying on it for your finances

- [ ] Install/update iPhone with the existing signing identity and verify old records.
- [ ] Run the Mac Catalyst app and verify local authentication.
- [ ] Import one real anonymized PDF and one screenshot; compare every extracted amount and date with the originals.
- [ ] Test the SMS shortcut with fictional text, then verify one real debit.
- [ ] Save and reopen an expense; check categories, line items and totals.
- [ ] Assign a merchant photo and verify it after relaunch.
- [ ] Export a small encrypted sync file; import on Mac and back on phone.
- [ ] Test a conflicting edit, deletion and re-import of an older sync file using disposable test records.
- [ ] Verify encrypted backup preview, wrong-password rejection and preservation of original data.
- [ ] Review monthly totals against bank statements, including UPI refunds, credit card repayments and internal transfers. MoneyLens is not a double-entry accounting system and does not automatically exclude transfers from spending.

## Project layout and further work

| Path | Purpose |
|---|---|
| MoneyLens/Domain | Shared Swift data models, receipt parser, analytics and sync ledger |
| MoneyLens/Services | Native storage, OCR, payments and integrations |
| MoneyLens/Views | SwiftUI mobile and Mac Catalyst screens |
| MoneyLens.xcodeproj | Native target and build settings |
| web/ | PWA implementation |
| tests/ | Web regressions and synthetic payment and taxonomy fixtures |
| Tests/MoneyLensCoreTests/ | Swift regression tests |

PRs 1–8 are merged: web/native expense integrity, secure backups, retailer parsing, India taxonomy, personalization, encrypted file sync and Mac Catalyst. Next priorities are real-invoice benchmarking, physical device interoperability, complete app backups, optional automatic sync, finance/accounting correctness and signed distribution. See [roadmap](MoneyLens_Future_Roadmap.md) for earlier proposals; use this README for current setup and limitations.

## Market Pulse research workspace

Open More > Market Pulse on iPhone, or Markets on Mac. 23 indicator profiles (16 attempted feeds), 1M/3M/1Y history where available, quote timestamps, cache, basis-point changes, educational explanations, research lenses and hypothetical scenario lab. No paid key required for core research. Unofficial feeds may be delayed or unavailable. Reference-only indicators have official links, not fabricated values. Optional AI briefing may incur charges. See [Market Pulse research guide](MARKET_PULSE_RESEARCH.md).
