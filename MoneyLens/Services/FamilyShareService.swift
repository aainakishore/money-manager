import Foundation

/// Reserved API for future family sharing. The offline build never contacts CloudKit.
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

    public init() {}

    /// The default build has no CloudKit entitlement. Never instantiate CKContainer.
    public enum Unavailable: LocalizedError {
        case notConfigured

        public var errorDescription: String? {
            "Family cloud sharing is not configured in this build. Your local expenses and encrypted file sync remain available."
        }
    }

    public func upload(summary: HouseholdSummary) async throws {
        throw Unavailable.notConfigured
    }

    public func fetchSummaries(householdID: String) async throws -> [HouseholdSummary] {
        throw Unavailable.notConfigured
    }
}
