import CloudKit
import Foundation

/// CloudKit-based family sharing service for shared dashboard summaries.
/// Only aggregates are uploaded — never raw transactions or items.
public actor FamilyShareService {
    public struct HouseholdSummary: Codable, Hashable {
        public var householdID: String
        public var memberAlias: String
        public var monthlyTotal: Decimal
        public var topCategory: String
        public var updatedAt: Date

        public init(householdID: String, memberAlias: String, monthlyTotal: Decimal, topCategory: String, updatedAt: Date = Date()) {
            self.householdID = householdID
            self.memberAlias = memberAlias
            self.monthlyTotal = monthlyTotal
            self.topCategory = topCategory
            self.updatedAt = updatedAt
        }
    }

    private let database = CKContainer.default().privateCloudDatabase
    public init() {}

    public func upload(summary: HouseholdSummary) async throws {
        let record = CKRecord(recordType: "FamilyHouseholdSummary")
        record["householdID"] = summary.householdID as CKRecordValue
        record["memberAlias"] = summary.memberAlias as CKRecordValue
        record["monthlyTotal"] = NSDecimalNumber(decimal: summary.monthlyTotal)
        record["topCategory"] = summary.topCategory as CKRecordValue
        record["updatedAt"] = summary.updatedAt as CKRecordValue

        _ = try await database.save(record)
    }

    public func fetchSummaries(householdID: String) async throws -> [HouseholdSummary] {
        let predicate = NSPredicate(format: "householdID == %@", householdID)
        let query = CKQuery(recordType: "FamilyHouseholdSummary", predicate: predicate)

        let (results, _) = try await database.records(matching: query)
        return results.compactMap { _, result in
            guard case .success(let record) = result,
                  let alias = record["memberAlias"] as? String,
                  let totalNumber = record["monthlyTotal"] as? NSNumber,
                  let topCategory = record["topCategory"] as? String,
                  let updatedAt = record["updatedAt"] as? Date else {
                return nil
            }
            return HouseholdSummary(
                householdID: householdID,
                memberAlias: alias,
                monthlyTotal: totalNumber.decimalValue,
                topCategory: topCategory,
                updatedAt: updatedAt
            )
        }
    }
}

