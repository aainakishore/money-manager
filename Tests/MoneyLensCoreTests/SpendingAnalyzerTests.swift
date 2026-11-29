import Foundation
import XCTest
@testable import MoneyLensCore

final class SpendingAnalyzerTests: XCTestCase {
    private var analyzer: SpendingAnalyzer!
    private var june: Date!

    override func setUp() {
        super.setUp()
        analyzer = SpendingAnalyzer(calendar: SampleData.calendar)
        june = SampleData.calendar.date(from: DateComponents(year: 2026, month: 6, day: 14))
    }

    func testMonthlyTotal() {
        let total = analyzer.monthlyTotal(for: SampleData.transactions, containing: june)
        XCTAssertEqual(total, 9505)
    }

    func testCategoryBreakdownUsesLineItems() {
        let categories = analyzer.categoryBreakdown(for: SampleData.transactions, containing: june)
        let beauty = categories.first { $0.category == .beauty }
        let supplements = categories.first { $0.category == .supplements }

        XCTAssertEqual(beauty?.amount, 834)
        XCTAssertEqual(supplements?.amount, 1248)
    }

    func testPriceIncreaseInsights() {
        let insights = analyzer.priceIncreaseInsights(for: SampleData.transactions, minimumPercentageIncrease: 10)

        XCTAssertTrue(insights.contains { insight in
            insight.itemName == "Greek Yogurt" &&
            insight.merchant == "Blinkit" &&
            insight.previousPrice == 80 &&
            insight.latestPrice == 95
        })
    }
}


final class NativeExpenseRegressionTests: XCTestCase {
    private let calendar = SampleData.calendar
    func testMerchantDateAndLineTotal() throws {
        let parser = ReceiptImportParser(calendar: calendar)
        let tx = try XCTUnwrap(parser.parse(text: """
        DMart
        28 Nov 2026
        Persimmon 500 g x2 Rs 100
        Grand Total Rs 100
        """, source: .manual))
        XCTAssertEqual(tx.merchant, "DMart")
        XCTAssertEqual(calendar.component(.day, from: tx.date), 28)
        XCTAssertEqual(calendar.component(.month, from: tx.date), 11)
        XCTAssertEqual(tx.amount, 100)
        XCTAssertEqual(tx.items.count, 1)
        XCTAssertEqual(tx.items.first?.quantity, 2)
        XCTAssertEqual(tx.items.first?.total, 100)
        XCTAssertEqual(tx.items.first?.category, .groceries)
    }

    func testCrossRetailerHistoryAndUnits() throws {
        let yesterday = Date(timeIntervalSince1970: 1_700_000_000)
        let today = yesterday.addingTimeInterval(86400)
        func tx(_ merchant: String, _ date: Date, _ name: String, _ price: Decimal) -> SpendTransaction {
            SpendTransaction(date: date, merchant: merchant, sourceApp: merchant, amount: price, category: .groceries, source: .manual, items: [LineItem(name: name, quantity: 1, unitPrice: price, category: .groceries)])
        }
        let history = SpendingAnalyzer(calendar: calendar).productHistories(for: [
            tx("Zepto", today, "Persimmon 500 g", 150),
            tx("DMart", yesterday, "Persimmon 250 g", 100),
            tx("Blinkit", yesterday, "Persimmon 2 pcs", 20)
        ])
        XCTAssertEqual(history.count, 1)
        XCTAssertEqual(history.first?.unit, "kg")
        XCTAssertEqual(history.first?.purchases.map(\.price), [400, 300])
    }

    func testCategoryBreakdownReconcilesAmount() {
        let date = Date()
        let tx = SpendTransaction(date: date, merchant: "DMart", sourceApp: "Manual", amount: 120, category: .groceries, source: .manual, items: [LineItem(name: "Milk", quantity: 1, unitPrice: 100, category: .groceries)])
        XCTAssertEqual(SpendingAnalyzer(calendar: calendar).categoryBreakdown(for: [tx], containing: date).reduce(Decimal.zero) { $0 + $1.amount }, 120)
    }
}
