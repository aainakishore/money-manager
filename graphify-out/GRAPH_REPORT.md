# Graph Report - /Users/eptr6dj/IdeaProjects/money-manager  (2026-07-02)

## Corpus Check
- 86 files · ~67,541 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 866 nodes · 2160 edges · 46 communities (40 shown, 6 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 67 edges (avg confidence: 0.8)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Decimal & String|Decimal & String]]
- [[_COMMUNITY_SpendTransactio & SpendingAnalyze|SpendTransactio & SpendingAnalyze]]
- [[_COMMUNITY_Codable & SpendCategory|Codable & SpendCategory]]
- [[_COMMUNITY_app.js & fmt()|app.js & fmt()]]
- [[_COMMUNITY_app.js & fmt()|app.js & fmt()]]
- [[_COMMUNITY_ReceiptImportPa & String|ReceiptImportPa & String]]
- [[_COMMUNITY_CorporateAction & CorporateAction|CorporateAction & CorporateAction]]
- [[_COMMUNITY_SpendingStore & .encrypt()|SpendingStore & .encrypt()]]
- [[_COMMUNITY_View & InsightsView.sw|View & InsightsView.sw]]
- [[_COMMUNITY_MarketIndicator & MarketDataServi|MarketIndicator & MarketDataServi]]
- [[_COMMUNITY_Community 10|Community 10]]
- [[_COMMUNITY_Community 11|Community 11]]
- [[_COMMUNITY_Community 12|Community 12]]
- [[_COMMUNITY_Community 13|Community 13]]
- [[_COMMUNITY_Community 14|Community 14]]
- [[_COMMUNITY_Community 15|Community 15]]
- [[_COMMUNITY_Community 16|Community 16]]
- [[_COMMUNITY_Community 17|Community 17]]
- [[_COMMUNITY_Community 18|Community 18]]
- [[_COMMUNITY_Community 19|Community 19]]
- [[_COMMUNITY_Community 20|Community 20]]
- [[_COMMUNITY_Community 21|Community 21]]
- [[_COMMUNITY_Community 22|Community 22]]
- [[_COMMUNITY_Community 23|Community 23]]
- [[_COMMUNITY_Community 24|Community 24]]
- [[_COMMUNITY_Community 25|Community 25]]
- [[_COMMUNITY_Community 26|Community 26]]
- [[_COMMUNITY_Community 27|Community 27]]
- [[_COMMUNITY_Community 28|Community 28]]
- [[_COMMUNITY_Community 29|Community 29]]
- [[_COMMUNITY_Community 30|Community 30]]
- [[_COMMUNITY_Community 31|Community 31]]
- [[_COMMUNITY_Community 32|Community 32]]
- [[_COMMUNITY_Community 33|Community 33]]
- [[_COMMUNITY_Community 34|Community 34]]
- [[_COMMUNITY_Community 35|Community 35]]
- [[_COMMUNITY_Community 36|Community 36]]
- [[_COMMUNITY_Community 37|Community 37]]
- [[_COMMUNITY_Community 38|Community 38]]
- [[_COMMUNITY_Community 39|Community 39]]
- [[_COMMUNITY_Community 40|Community 40]]
- [[_COMMUNITY_Community 41|Community 41]]
- [[_COMMUNITY_Community 42|Community 42]]
- [[_COMMUNITY_Community 43|Community 43]]
- [[_COMMUNITY_Community 44|Community 44]]
- [[_COMMUNITY_Community 45|Community 45]]

## God Nodes (most connected - your core abstractions)
1. `SpendingStore` - 150 edges
2. `Decimal` - 94 edges
3. `SpendTransaction` - 72 edges
4. `SpendingAnalyzer` - 35 edges
5. `Foundation` - 30 edges
6. `PortfolioHolding` - 27 edges
7. `ReceiptImportParser` - 25 edges
8. `LineItem` - 24 edges
9. `SwiftUI` - 21 edges
10. `TransactionSource` - 20 edges

## Surprising Connections (you probably didn't know these)
- `MoneyLensApp` --calls--> `AppLockManager`  [INFERRED]
  MoneyLens/App/MoneyLensApp.swift → MoneyLens/App/AppLockManager.swift
- `MoneyLensApp` --calls--> `SpendingStore`  [INFERRED]
  MoneyLens/App/MoneyLensApp.swift → MoneyLens/Services/SpendingStore.swift
- `SpendingStore` --calls--> `CorporateActionsEngine`  [INFERRED]
  MoneyLens/Services/SpendingStore.swift → MoneyLens/Domain/CorporateActionsEngine.swift
- `SpendingStore` --calls--> `PortfolioAnalyzer`  [INFERRED]
  MoneyLens/Services/SpendingStore.swift → MoneyLens/Domain/PortfolioAnalyzer.swift
- `ImportView` --calls--> `ReceiptImportParser`  [INFERRED]
  MoneyLens/Views/ImportView.swift → MoneyLens/Domain/ReceiptImportParser.swift

## Import Cycles
- None detected.

## Communities (46 total, 6 thin omitted)

### Community 0 - "Decimal & String"
Cohesion: 0.07
Nodes (63): Hashable, Identifiable, AccountKind, bank, fixedDeposit, mutualFund, other, stocks (+55 more)

### Community 1 - "SpendTransactio & SpendingAnalyze"
Cohesion: 0.07
Nodes (29): ClosedRange, DateFormatter, DateInterval, IndexSet, SampleData, Calendar, Date, Int (+21 more)

### Community 2 - "Codable & SpendCategory"
Cohesion: 0.07
Nodes (42): CaseIterable, Codable, LocalizedError, SpendCategory, beauty, bills, clothing, foodDelivery (+34 more)

### Community 3 - "app.js & fmt()"
Cohesion: 0.09
Nodes (39): allCategories(), bindEvents(), BUILTIN_CATEGORIES, CATEGORY_RULES, categoryMeta(), COLOR_PALETTE_CUSTOM, computePriceInsights(), dashboard() (+31 more)

### Community 4 - "app.js & fmt()"
Cohesion: 0.09
Nodes (39): allCategories(), bindEvents(), BUILTIN_CATEGORIES, CATEGORY_RULES, categoryMeta(), COLOR_PALETTE_CUSTOM, computePriceInsights(), dashboard() (+31 more)

### Community 5 - "ReceiptImportPa & String"
Cohesion: 0.12
Nodes (19): ReceiptFormat, orderSummary, pdfTaxInvoice, upiPayment, ReceiptImportParser, Bool, Calendar, Date (+11 more)

### Community 6 - "CorporateAction & CorporateAction"
Cohesion: 0.09
Nodes (23): CorporateAction, CorporateActionKind, bonus, dividend, merger, split, CorporateActionsEngine, Date (+15 more)

### Community 7 - "SpendingStore & .encrypt()"
Cohesion: 0.11
Nodes (3): SpendingStore, SpendCategory, UUID

### Community 8 - "View & InsightsView.sw"
Cohesion: 0.14
Nodes (30): Binding, ActionQueueCard, BudgetGuardrailsCard, CashflowForecastCard, DedupeQueueCard, ForecastRow, FraudAlertsCard, GoalBucketCard (+22 more)

### Community 9 - "MarketIndicator & MarketDataServi"
Cohesion: 0.10
Nodes (24): Equatable, MarketSignal, IndicatorUpdate, MarketIndicator, MarketSignal, bearish, bullish, loading (+16 more)

### Community 10 - "Community 10"
Cohesion: 0.13
Nodes (16): CoreImage, CoreImage.CIFilterBuiltins, String, UIImage, URL, TargetApp, anyUPI, gpay (+8 more)

### Community 11 - "Community 11"
Cohesion: 0.18
Nodes (8): SMSTransaction, SMSTransactionParser, Bool, Date, String, ImportView, PhotosPickerItem, SpendCategory

### Community 12 - "Community 12"
Cohesion: 0.17
Nodes (3): Data, String, Set

### Community 13 - "Community 13"
Cohesion: 0.20
Nodes (10): CASHolding, CASPortfolioParser, String, SourcePermission, SourcesView, Bool, Data, String (+2 more)

### Community 14 - "Community 14"
Cohesion: 0.14
Nodes (13): AppIntent, AppIntents, AppShortcut, AppShortcutsProvider, IntentResult, LocalizedStringResource, LogSpendIntent, MoneyLensAppShortcuts (+5 more)

### Community 15 - "Community 15"
Cohesion: 0.19
Nodes (11): CGFloat, Content, Color, MoneyLensCard, MoneyLensScreen, MoneyLensSectionLabel, MoneyLensTheme, SpendCategory (+3 more)

### Community 16 - "Community 16"
Cohesion: 0.16
Nodes (12): ButtonStyle, Configuration, CategoryReviewSheet, ImportSamples, ParsedTransactionCard, PrimaryMoneyLensButtonStyle, ReceiptDiffCard, SecondaryMoneyLensButtonStyle (+4 more)

### Community 17 - "Community 17"
Cohesion: 0.13
Nodes (9): ContentView, MarketSignal, SecurityCenterView, DetailLine, String, String, TransactionRow, TransactionsView (+1 more)

### Community 18 - "Community 18"
Cohesion: 0.21
Nodes (10): CryptoKit, SecureStorageError, encryptionFailed, keychainReadFailed, keychainWriteFailed, SecureStorageService, Data, String (+2 more)

### Community 19 - "Community 19"
Cohesion: 0.31
Nodes (4): PortfolioAnalyzer, Date, Double, String

### Community 20 - "Community 20"
Cohesion: 0.17
Nodes (12): LiabilityKind, carLoan, creditCard, educationLoan, homeLoan, other, personalLoan, AssetEditorSheet (+4 more)

### Community 22 - "Community 22"
Cohesion: 0.19
Nodes (10): DashboardView, DonutChart, DonutSlice, MerchantBars, MetricTile, MonthHeader, RecentOrders, Double (+2 more)

### Community 23 - "Community 23"
Cohesion: 0.23
Nodes (4): Combine, Foundation, MoneyLensCore, XCTest

### Community 24 - "Community 24"
Cohesion: 0.18
Nodes (5): LocalAuthentication, AppLockManager, Bool, AppLockOverlay, UserDefaults

### Community 25 - "Community 25"
Cohesion: 0.17
Nodes (5): ActionQueueService, CashbackOptimizer, FraudAnomalyDetector, MonthlyJournalGenerator, String

### Community 28 - "Community 28"
Cohesion: 0.22
Nodes (7): App, AppState, Int, String, MoneyLensApp, URL, Scene

### Community 29 - "Community 29"
Cohesion: 0.31
Nodes (5): CloudKit, FamilyShareService, HouseholdSummary, Date, String

### Community 30 - "Community 30"
Cohesion: 0.22
Nodes (7): error, ReceiptTextRecognizer, ReceiptTextRecognizerError, invalidImage, String, UIImage, Vision

### Community 31 - "Community 31"
Cohesion: 0.39
Nodes (4): CategoryLearner, SpendCategory, String, Sendable

### Community 32 - "Community 32"
Cohesion: 0.25
Nodes (7): name, private, scripts, build, preview, type, version

### Community 33 - "Community 33"
Cohesion: 0.29
Nodes (4): DeviceIntegrityCheck, Bool, String, UIKit

### Community 34 - "Community 34"
Cohesion: 0.29
Nodes (4): Notification.Name, SensitiveClipboardGuard, String, TimeInterval

### Community 35 - "Community 35"
Cohesion: 0.29
Nodes (3): BackupPreview, Date, Int

### Community 36 - "Community 36"
Cohesion: 0.29
Nodes (5): BillEditorSheet, BillsCockpitView, Date, Double, String

### Community 37 - "Community 37"
Cohesion: 0.33
Nodes (5): Charts, HoldingEditorSheet, StatPill, Double, String

### Community 38 - "Community 38"
Cohesion: 0.47
Nodes (3): MarketPulseView, SignalRow, String

### Community 39 - "Community 39"
Cohesion: 0.40
Nodes (4): FinanceNewsService, Date, String, ObservableObject

### Community 40 - "Community 40"
Cohesion: 0.40
Nodes (4): DedupeMatchCard, DedupeReviewView, DedupeTransactionLine, String

### Community 41 - "Community 41"
Cohesion: 0.50
Nodes (3): outputs, root, webDir

### Community 42 - "Community 42"
Cohesion: 0.50
Nodes (3): port, root, types

## Knowledge Gaps
- **103 isolated node(s):** `LocalAuthentication`, `AppIntents`, `split`, `bonus`, `dividend` (+98 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `SpendingStore` connect `SpendingStore & .encrypt()` to `Decimal & String`, `SpendTransactio & SpendingAnalyze`, `Codable & SpendCategory`, `CorporateAction & CorporateAction`, `View & InsightsView.sw`, `Community 10`, `Community 11`, `Community 12`, `Community 13`, `Community 14`, `Community 17`, `Community 19`, `Community 20`, `Community 21`, `Community 22`, `Community 23`, `Community 25`, `Community 26`, `Community 27`, `Community 28`, `Community 29`, `Community 35`, `Community 36`, `Community 37`, `Community 39`, `Community 40`?**
  _High betweenness centrality (0.263) - this node is a cross-community bridge._
- **Why does `Decimal` connect `Decimal & String` to `SpendTransactio & SpendingAnalyze`, `ReceiptImportPa & String`, `CorporateAction & CorporateAction`, `SpendingStore & .encrypt()`, `View & InsightsView.sw`, `Community 10`, `Community 11`, `Community 12`, `Community 13`, `Community 14`, `Community 15`, `Community 22`, `Community 29`?**
  _High betweenness centrality (0.112) - this node is a cross-community bridge._
- **Why does `SpendTransaction` connect `SpendTransactio & SpendingAnalyze` to `Decimal & String`, `Codable & SpendCategory`, `ReceiptImportPa & String`, `SpendingStore & .encrypt()`, `Community 40`, `Community 10`, `Community 11`, `Community 12`, `Community 14`, `Community 16`, `Community 17`, `Community 21`, `Community 22`, `Community 31`?**
  _High betweenness centrality (0.103) - this node is a cross-community bridge._
- **Are the 13 inferred relationships involving `SpendingStore` (e.g. with `MoneyLensApp` and `.perform()`) actually correct?**
  _`SpendingStore` has 13 INFERRED edges - model-reasoned connections that need verification._
- **Are the 4 inferred relationships involving `SpendTransaction` (e.g. with `.perform()` and `.paymentQueue()`) actually correct?**
  _`SpendTransaction` has 4 INFERRED edges - model-reasoned connections that need verification._
- **What connects `LocalAuthentication`, `AppIntents`, `split` to the rest of the system?**
  _103 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Decimal & String` be split into smaller, more focused modules?**
  _Cohesion score 0.07132549989692846 - nodes in this community are weakly interconnected._