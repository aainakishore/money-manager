import Foundation
import XCTest
@testable import MoneyLensCore

final class PortableBackupTests: XCTestCase {
    private let passphrase = "test-passphrase-2026"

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
}
