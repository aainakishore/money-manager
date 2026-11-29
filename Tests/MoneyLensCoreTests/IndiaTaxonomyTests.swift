import Foundation
import XCTest
@testable import MoneyLensCore

final class IndiaTaxonomyTests: XCTestCase {
    func testBuiltInCategoryCoverage() {
        XCTAssertGreaterThanOrEqual(SpendCategory.allCases.count, 30)
        XCTAssertGreaterThanOrEqual(SpendCategory.allCases.reduce(0) { $0 + $1.subcategories.count }, 350)
        XCTAssertEqual(SpendCategory.suggestedDetail(for: "FASTag recharge")?.subcategory, "FASTag & toll")
        XCTAssertEqual(SpendCategory.suggestedDetail(for: "toor dal 1 kg")?.subcategory, "Dal & pulses")
        XCTAssertEqual(SpendCategory.suggestedDetail(for: "puja samagri")?.category, .festivals)
    }
    func testSubcategoryAndAliasPersistence() throws {
        let item = LineItem(name: "Amarphal 500 g", quantity: 1, unitPrice: 100, category: .groceries, subcategory: "Fresh fruits", productAlias: "Persimmon")
        let tx = SpendTransaction(date: Date(), merchant: "DMart", sourceApp: "Manual", amount: 110, category: .groceries, source: .manual, items: [item], subcategory: "Fresh fruits")
        let decoded = try JSONDecoder().decode(SpendTransaction.self, from: JSONEncoder().encode(tx))
        XCTAssertEqual(decoded.items.first?.productAlias, "Persimmon")
        XCTAssertEqual(decoded.subcategory, "Fresh fruits")
        XCTAssertEqual(SpendingAnalyzer().subcategoryBreakdown(for: [tx], containing: tx.date).reduce(Decimal.zero) { $0 + $1.amount }, 110)
    }
    func testConfirmedProductAliasAcrossStores() {
        let date = Date()
        let first = SpendTransaction(date: date.addingTimeInterval(-86400), merchant: "DMart", sourceApp: "Manual", amount: 100, category: .groceries, source: .manual, items: [LineItem(name: "Amarphal 500 g", quantity: 1, unitPrice: 100, category: .groceries, productAlias: "Persimmon")])
        let second = SpendTransaction(date: date, merchant: "Zepto", sourceApp: "Manual", amount: 60, category: .groceries, source: .manual, items: [LineItem(name: "Persimmon 250 g", quantity: 1, unitPrice: 60, category: .groceries, productAlias: "Persimmon")])
        let history = SpendingAnalyzer().productHistories(for: [second, first])
        XCTAssertEqual(history.count, 1)
        XCTAssertEqual(history.first?.purchases.map(\.price), [200, 240])
    }
}
