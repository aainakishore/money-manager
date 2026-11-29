import Foundation
import XCTest
@testable import MoneyLensCore

final class ExpenseQueryTests: XCTestCase {
    func testMerchantKey() {
        XCTAssertEqual(ExpenseQuery.merchantKey("  DMaRT   Store "), "dmart store")
    }
    func testSearchAndCategoryAndDate() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let item = LineItem(name: "Amarphal 500 g", quantity: 1, unitPrice: 100, category: .groceries, subcategory: "Fresh fruits", productAlias: "Persimmon")
        let tx = SpendTransaction(date: date, merchant: "DMart", sourceApp: "Manual", amount: 100, category: .shopping, source: .manual, items: [item])
        XCTAssertTrue(ExpenseQuery.matches(tx, search: "dmart persimmon", category: .groceries, start: date))
        XCTAssertFalse(ExpenseQuery.matches(tx, category: .medical))
        XCTAssertFalse(ExpenseQuery.matches(tx, endExclusive: date))
        XCTAssertTrue(ExpenseQuery.matches(tx, search: "fresh fruits"))
    }
}
