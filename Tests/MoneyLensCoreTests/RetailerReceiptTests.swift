import Foundation
import XCTest
@testable import MoneyLensCore

final class RetailerReceiptTests: XCTestCase {
    struct Fixture: Decodable {
        let merchant: String
        let text: String
        let amount: Decimal
        let name: String
        let quantity: Int
        let line: Decimal
        let id: String
        let fee: Decimal?
        let discount: Decimal?
        let tax: Decimal?
    }

    func testSharedRetailerFixtures() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("tests/fixtures/retailer-receipts.json")
        let fixtures = try JSONDecoder().decode([Fixture].self, from: Data(contentsOf: url))
        let parser = ReceiptImportParser(calendar: SampleData.calendar)
        for fixture in fixtures {
            let tx = try XCTUnwrap(parser.parse(text: fixture.text, source: .manual), fixture.merchant)
            XCTAssertEqual(tx.merchant, fixture.merchant)
            XCTAssertEqual(tx.amount, fixture.amount)
            XCTAssertEqual(SampleData.calendar.component(.day, from: tx.date), 28)
            XCTAssertEqual(SampleData.calendar.component(.month, from: tx.date), 11)
            XCTAssertEqual(tx.items.count, 1, fixture.merchant)
            XCTAssertEqual(tx.items.first?.name, fixture.name)
            XCTAssertEqual(tx.items.first?.quantity, fixture.quantity)
            XCTAssertEqual(tx.items.first?.total, fixture.line)
            XCTAssertEqual(tx.receipt?.invoiceNumber, fixture.id)
            if let fee = fixture.fee { XCTAssertEqual(tx.receipt?.fees, fee) }
            if let discount = fixture.discount { XCTAssertEqual(tx.receipt?.discount, discount) }
            if let tax = fixture.tax { XCTAssertEqual(tx.receipt?.tax, tax) }
        }
    }

    func testUnknownTableDoesNotInventItems() throws {
        let tx = try XCTUnwrap(ReceiptImportParser().parse(text: "Merchant: Shop\nTax Invoice\nProduct 100 200 300\nGrand Total 300", source: .manual))
        XCTAssertTrue(tx.items.isEmpty)
        XCTAssertTrue(tx.receipt?.warnings.contains("No reliable item rows found") == true)
    }

    func testReceiptEvidenceIsOptionalInLegacyRecords() throws {
        let original = SampleData.transactions[0]
        let data = try JSONEncoder().encode(original)
        let restored = try JSONDecoder().decode(SpendTransaction.self, from: data)
        XCTAssertNil(restored.receipt)
    }
}
