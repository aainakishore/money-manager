import Foundation
import XCTest
@testable import MoneyLensCore

final class SyncLedgerTests: XCTestCase {
    func transaction() -> SpendTransaction {
        SpendTransaction(date: Date(timeIntervalSince1970: 1_700_000_000), merchant: "DMart", sourceApp: "Manual", amount: 100, category: .groceries, source: .manual, items: [])
    }
    func testDeletionSurvivesOldFileAndReimport() throws {
        let tx = transaction()
        let initial = SyncLedger.bootstrap([tx])
        let deleted = try initial.updating([])
        XCTAssertTrue(try deleted.merged(with: initial).transactions.isEmpty)
        XCTAssertTrue(try initial.merged(with: deleted).transactions.isEmpty)
        XCTAssertEqual(try SyncLedger.decode(deleted.encoded()), deleted)
    }
    func testConcurrentEditsAndResolution() throws {
        let tx = transaction()
        let initial = SyncLedger.bootstrap([tx])
        var a = tx; a.amount = 110
        var b = tx; b.amount = 120
        let local = try initial.updating([a]), remote = try initial.updating([b])
        XCTAssertEqual(try local.conflicts(with: remote), [tx.id])
        XCTAssertThrowsError(try local.merged(with: remote))
        let resolved = try local.merged(with: remote, policy: .keepIncoming)
        XCTAssertEqual(resolved.transactions.first?.amount, 120)
        XCTAssertEqual(try resolved.merged(with: local).transactions.first?.amount, 120)
        XCTAssertEqual(try resolved.merged(with: remote).transactions.first?.amount, 120)
    }
    func testIndependentPurchasesStaySeparate() throws {
        let a = transaction(), b = transaction()
        let first = SyncLedger.bootstrap([a]), second = SyncLedger.bootstrap([b])
        XCTAssertEqual(try first.merged(with: second).transactions.count, 2)
        XCTAssertEqual(try first.updating([a]), first)
    }
    func testEncryptedWireRoundTrip() throws {
        let ledger = SyncLedger.bootstrap([transaction()])
        let data = try PortableBackup.seal(ledger.encoded(), passphrase: "sync-test-password")
        XCTAssertEqual(try SyncLedger.decode(PortableBackup.open(data, passphrase: "sync-test-password")), ledger)
        XCTAssertThrowsError(try PortableBackup.open(data, passphrase: "bad-password"))
    }
}
