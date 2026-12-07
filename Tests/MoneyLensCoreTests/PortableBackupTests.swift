import Foundation
import XCTest
@testable import MoneyLensCore

final class PortableBackupTests: XCTestCase {
    private let passphrase = "test-passphrase-2026"

    func testUPIHandoffDoesNotCountAsDebitBeforeConfirmation() throws {
        var payment = SampleData.transactions[0]
        payment.source = .upiDeepLink
        payment.upiPending = true
        let ledger = SyncLedger.bootstrap([payment])
        let pending = try XCTUnwrap(SyncLedger.decode(ledger.encoded()).transactions.first)
        XCTAssertEqual(pending.bankDebit, 0)
        payment.upiPending = false
        let confirmed = try SyncLedger.decode(ledger.updating([payment]).encoded()).transactions
        XCTAssertEqual(confirmed.map(\.id), [payment.id])
        XCTAssertEqual(confirmed.first?.bankDebit, payment.amount)
    }

    func testLiteTopUpAndPurchaseCountOnce() throws {
        var topUp = SampleData.transactions[0]
        topUp.amount = 2000
        topUp.items = []
        topUp.liteTopUp = true
        var cab = SampleData.transactions[1]
        cab.date = topUp.date.addingTimeInterval(5 * 86400)
        cab.amount = 300
        cab.items = []
        cab.liteFundingID = topUp.id
        let ledger = try SyncLedger.decode(SyncLedger.bootstrap([topUp, cab]).encoded())
        try UPILiteLedger.validate(ledger.transactions)
        XCTAssertEqual(UPILiteLedger.remaining(for: topUp, in: ledger.transactions), 1700)
        XCTAssertEqual(ledger.transactions.reduce(0) { $0 + $1.bankDebit }, 2000)
        XCTAssertThrowsError(try UPILiteLedger.validate([cab]))
        cab.amount = 2001
        XCTAssertThrowsError(try UPILiteLedger.validate([topUp, cab]))
    }

    func testHouseholdSplitAcrossIncomeChanges() throws {
        var plan = HouseholdPlan()
        plan.costs = [HouseholdCost(name: "Shared", amount: 100000)]
        XCTAssertNil(plan.firstShare)
        plan.first.income = 80000
        plan.second.income = 200000
        XCTAssertEqual(plan.firstShare, Decimal(string: "28571.43"))
        plan.first.income = 0
        XCTAssertEqual(plan.firstShare, 0)
        plan.custom = true
        plan.firstPercent = 10
        XCTAssertEqual(plan.firstShare, 10000)
        XCTAssertEqual(try JSONDecoder().decode(HouseholdPlan.self, from: JSONEncoder().encode(plan)), plan)
    }

    func testRoundTripRandomSaltAndWrongPassword() throws {
        let plain = Data("private test transactions".utf8)
        let first = try PortableBackup.seal(plain, passphrase: passphrase)
        let second = try PortableBackup.seal(plain, passphrase: passphrase)
        XCTAssertNotEqual(first, second)
        XCTAssertTrue(PortableBackup.isVersion2(first))
        XCTAssertEqual(try PortableBackup.open(first, passphrase: passphrase), plain)
        XCTAssertThrowsError(try PortableBackup.open(first, passphrase: "wrong-passphrase"))
        XCTAssertThrowsError(try PortableBackup.seal(plain, passphrase: ""))
    }

    func testTamperingRejected() throws {
        var encrypted = try PortableBackup.seal(Data("secret".utf8), passphrase: passphrase)
        encrypted[encrypted.count - 1] ^= 1
        XCTAssertThrowsError(try PortableBackup.open(encrypted, passphrase: passphrase))
        XCTAssertThrowsError(try PortableBackup.open(Data("MLBK2".utf8), passphrase: passphrase))
    }

    func testLegacyRequiresExplicitOptIn() throws {
        let plain = Data("old backup".utf8)
        let key = Array("old".utf8)
        let legacy = Data(plain.enumerated().map { index, byte in byte ^ key[index % key.count] })
        XCTAssertThrowsError(try PortableBackup.open(legacy, passphrase: "old"))
        XCTAssertEqual(try PortableBackup.open(legacy, passphrase: "old", allowLegacy: true), plain)
        XCTAssertThrowsError(try PortableBackup.open(plain, passphrase: ""))
        XCTAssertEqual(try PortableBackup.open(plain, passphrase: "", allowLegacy: true), plain)
    }

    func testMergePreservesSimilarPurchasesAndCurrentEdits() throws {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let first = SpendTransaction(date: date, merchant: "DMart", sourceApp: "Manual", amount: 100, category: .groceries, source: .manual, items: [])
        var second = first
        second.id = UUID()
        var oldCopy = first
        oldCopy.amount = 99
        let merged = try PortableBackup.merge(existing: [first], incoming: [oldCopy, second, second])
        XCTAssertEqual(merged.count, 2)
        XCTAssertEqual(merged.first(where: { $0.id == first.id })?.amount, 100)
        XCTAssertTrue(merged.contains { $0.id == second.id })
        XCTAssertThrowsError(try PortableBackup.merge(existing: [], incoming: [first, oldCopy]))
    }

    func testDecodeValidatedTransactions() throws {
        let rows = SampleData.transactions
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        XCTAssertEqual(try PortableBackup.decodeTransactions(encoder.encode(rows)), rows)
        XCTAssertThrowsError(try PortableBackup.decodeTransactions(Data("{}".utf8)))
        var invalid = rows[0]
        invalid.amount = -1
        XCTAssertThrowsError(try PortableBackup.decodeTransactions(encoder.encode([invalid])))
    }

    func testCreditAndLegacyDebitRoundTripTogether() throws {
        let debit = SampleData.transactions[0]
        var refund = debit
        refund.id = UUID()
        refund.items = []
        refund.creditKind = .refund
        let restored = try SyncLedger.decode(SyncLedger.bootstrap([debit, refund]).encoded()).transactions

        XCTAssertEqual(restored.first { $0.id == debit.id }?.isCredit, false)
        XCTAssertEqual(restored.first { $0.id == refund.id }?.creditKind, .refund)
        XCTAssertEqual(restored.first { $0.id == refund.id }?.amount, refund.amount)
        XCTAssertEqual(restored.filter { ExpenseQuery.matches($0, search: "refund") }.map(\.id), [refund.id])
    }
}
