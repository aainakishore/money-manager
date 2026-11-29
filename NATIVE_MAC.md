# Native Mac application (PR 8)

## Run
Open MoneyLens.xcodeproj in Xcode 16 or later on a supported Mac (macOS 14+ minimum for the iOS 17 Catalyst target). Select MoneyLens scheme and My Mac (Mac Catalyst), choose your signing team if needed, and Run (Command-R). The existing iPhone scheme remains available. This is a native Mac Catalyst application, not a pure AppKit target, and does not install the GitHub Pages web app.

Desktop sidebar, wide dashboard with month navigation, category chart and merchant totals, expense table and modal editor, split receipt import and review, Finder drop of one PDF or image, and direct Sources/Sync, Portfolio, Bills and Security navigation. File imports require explicit review; 25 MB file limit and existing PDF page limit apply. Shortcuts: Command-N manual expense, Command-O choose receipt, Command-1 through 5 Dashboard/Expenses/Import/Insights/Sync, Command-F on Expenses, Shift-Command-L lock. UPI handoff remains phone-only.

No database changes; Catalyst uses a distinct local app container. Use PR 7 encrypted transaction file sync to transfer records, not automatic cloud sync. iOS jailbreak heuristics are skipped on Mac. App lock uses device owner authentication and fails closed if unavailable; ensure device credentials are configured, especially on a simulator or test machine. Removed unauthenticated lock disable on the lock screen. This is not a signed/notarized distributable .app; CI only builds without signing. Physical Mac and iPhone verification, PhotosPicker and Finder drops, Keychain persistence, local authentication, and file sync are required before treating as production-ready. Desktop charts and expense list use real recorded data; other legacy analytical modules are unchanged. Unsaved view drafts may be discarded when navigating away. No new CloudKit entitlements or automatic cloud sync.

CI: Swift tests and executable checks, iOS Simulator compile, separate Mac Catalyst build. Do not merge until all checks pass.
