
import Foundation

/// Retailer label profiles and conservative, header-driven table/inline parsing.
/// Only explicitly supported layouts are interpreted; unknown rows require review.
enum RetailerReceiptEngine {
    struct Row {
        var name: String
        var quantity: Int
        var total: Decimal
    }
    struct Result {
        var rows: [Row]
        var total: Decimal?
        var evidence: ReceiptEvidence
    }
    private static let profiles: [String: String] = [
        "DMart": #"(?i)^(?:net payable|net amount|bill total|grand total)\b"#,
        "Zepto": #"(?i)^(?:amount paid|total paid|to pay)\b"#,
        "Blinkit": #"(?i)^(?:invoice value|invoice total|amount paid)\b"#,
        "MilkBasket": #"(?i)^(?:total amount|amount debited|amount paid)\b"#,
        "Instamart": #"(?i)^(?:to pay|amount paid|bill total)\b"#,
        "Amazon": #"(?i)^(?:order total|grand total|invoice total)\b"#,
        "Swiggy": #"(?i)^(?:bill total|to pay|amount paid)\b"#,
        "Zomato": #"(?i)^(?:grand total|amount paid|to pay)\b"#
    ]

    private static func groups(_ text: String, _ pattern: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let match = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { index in
            Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
        }
    }
    private static func number(_ text: String) -> Decimal? {
        guard let m = groups(text.trimmingCharacters(in: .whitespaces), #"(?i)^(?:₹|rs\.?|inr)?\s*(-?[\d,]+(?:\.\d{1,2})?)$"#) else { return nil }
        return Decimal(string: m[1].replacingOccurrences(of: ",", with: ""), locale: Locale(identifier: "en_US_POSIX"))
    }
    private static func labeled(_ lines: [String], _ pattern: String) -> Decimal? {
        for i in lines.indices.reversed() {
            guard let label = lines[i].range(of: pattern, options: .regularExpression) else { continue }
            let tail = lines[i][label.upperBound...].trimmingCharacters(in: CharacterSet(charactersIn: " :=–"))
            if let value = number(tail) { return value }
            if tail.isEmpty && i + 1 < lines.count, let value = number(lines[i+1]) { return value }
        }
        return nil
    }
    private static func sumLabels(_ lines: [String], _ pattern: String) -> Decimal? {
        let values = lines.compactMap { line -> Decimal? in
            guard let label = line.range(of: pattern, options: .regularExpression) else { return nil }
            return number(line[label.upperBound...].trimmingCharacters(in: CharacterSet(charactersIn: " :=–")))
        }
        return values.isEmpty ? nil : values.reduce(.zero, +)
    }
    private static func row(_ name: String, _ quantity: Decimal?, _ total: Decimal?) -> Row? {
        let clean = name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard clean.count >= 2, clean.range(of: #"[a-z]"#, options: [.regularExpression,.caseInsensitive]) != nil,
              let quantity, quantity > 0, quantity <= 10000,
              let total, total > 0 else { return nil }
        let q = NSDecimalNumber(decimal: quantity).intValue
        guard Decimal(q) == quantity else { return nil } // fractional pack count needs manual review
        return Row(name: clean, quantity: q, total: total)
    }
    private static func table(_ lines: [String]) -> [Row] {
        var header: (name: Int, qty: Int, total: Int, count: Int)?
        var rows: [Row] = []
        for line in lines {
            let parts = line.replacingOccurrences(of: #"\s*\|\s*|\t+|\s{2,}"#, with: "\u{001F}", options: .regularExpression)
                .components(separatedBy: "\u{001F}").map { $0.trimmingCharacters(in: .whitespaces) }
            let h = parts.map { $0.lowercased() }
            if let name = h.firstIndex(where: { ["item","item name","item description","product","product name","description","particulars"].contains($0) }),
               let qty = h.firstIndex(where: { ["qty","quantity","nos"].contains($0) }),
               let total = h.firstIndex(where: { ["amount","total","line total","net amount","total amount","final amount"].contains($0) }) {
                header = (name, qty, total, parts.count)
                continue
            }
            guard let cols = header else { continue }
            if groups(line, #"(?i)^(?:grand total|total|invoice value|sub\s*total|amount paid|net payable|bill total|order total|to pay)\b"#) != nil { header = nil; continue }
            guard parts.count == cols.count else { continue }
            if let parsed = row(parts[cols.name], number(parts[cols.qty]), number(parts[cols.total])) { rows.append(parsed) }
        }
        return rows
    }
    private static func inline(_ lines: [String]) -> [Row] {
        let excluded = #"(?i)^(?:total|sub\s*total|grand|paid|order|invoice|bill|tax|gst|cgst|sgst|igst|delivery|discount|coupon|platform|packaging|handling|shipping|amount|net|payment|sold by|seller|merchant|ship to|date|round off|to pay|mrp|balance|cash|change|customer|address|phone|hsn)\b"#
        var i = 0
        var rows: [Row] = []
        while i < lines.count {
            var line = lines[i]
            i += 1
            guard groups(line, excluded) == nil, !line.contains("|") else { continue }
            if groups(line, #"(?i)(?:₹|rs\.?|inr)\s*\d"#) == nil {
                var j = i
                var parts = [line]
                if j < lines.count, groups(lines[j], #"(?i)^\d+(?:\.\d+)?\s*(?:kg|g|gm|ml|l|pcs?|pack)\b"#) != nil { parts.append(lines[j]); j += 1 }
                if j < lines.count, groups(lines[j], #"(?i)^(?:₹|rs\.?|inr)\s*[\d,]+(?:\.\d{1,2})?$"#) != nil {
                    parts.append(lines[j]); line = parts.joined(separator: " "); i = j + 1
                }
            }
            guard let m = groups(line, #"(?i)^(.+?)\s+(?:₹|rs\.?|inr)\s*([\d,]+(?:\.\d{1,2})?)$"#) else { continue }
            var name = m[1]
            var q: Decimal? = 1
            if let suffix = groups(name, #"(?i)\s+[x×]\s*(\d+(?:\.\d+)?)$"#) {
                q = number(suffix[1]); name = String(name.dropLast(suffix[0].count))
            } else if let prefix = groups(name, #"(?i)^(\d+(?:\.\d+)?)\s*[x×]\s+(.+)$"#) {
                q = number(prefix[1]); name = prefix[2]
            }
            guard groups(name, #"(?i)(?:₹|rs\.?|inr)\s*\d"#) == nil else { continue }
            if let parsed = row(name, q, number(m[2])) { rows.append(parsed) }
        }
        return rows
    }

    static func parse(_ text: String, merchant: String, hasDate: Bool) -> Result {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let profile = profiles[merchant]
        let explicit = labeled(lines, #"(?i)^(?:amount paid|total paid|grand total|net payable|amount payable|to pay|order total|bill total)\b"#)
            ?? profile.flatMap { labeled(lines, $0) }
            ?? labeled(lines, #"(?i)^(?:invoice value|invoice total|total amount|total)\b(?!\s+(?:tax|gst|discount|items|quantity|savings))"#)
        let tableRows = table(lines)
        let rows = tableRows.isEmpty ? inline(lines) : tableRows
        let id = lines.compactMap { groups($0, #"(?i)^(?:invoice|bill|order)\s*(?:number|no\.?|id|#)\s*[:#-]?\s*([a-z0-9][a-z0-9/_-]{1,79})$"#)?[1] }.first
        let subtotal = labeled(lines, #"(?i)^(?:items? subtotal|item total|sub\s*total)\b"#)
        let fees = sumLabels(lines, #"(?i)^(?:delivery(?: fee| charges?)?|handling(?: fee| charges?)?|platform(?: fee| charges?)?|packaging(?: fee| charges?)?|shipping(?: fee| charges?)?)\b"#)
        let discount = labeled(lines, #"(?i)^(?:total discount|coupon discount|discount|coupon savings)\b"#).map { $0.magnitude }
        let tax = labeled(lines, #"(?i)^(?:total gst|total tax|gst|tax)\b"#) ?? sumLabels(lines, #"(?i)^(?:cgst|sgst|igst)\b"#)
        let sum = rows.reduce(Decimal.zero) { $0 + $1.total }
        let amount = explicit ?? sum
        var warnings: [String] = []
        if merchant.lowercased().hasPrefix("unknown") { warnings.append("Merchant not identified") }
        if explicit == nil { warnings.append("Total not explicitly identified; confirm amount paid") }
        if rows.isEmpty { warnings.append("No reliable item rows found") }
        if !hasDate { warnings.append("Purchase date not identified") }
        if !rows.isEmpty && (sum + (fees ?? 0) + (tax ?? 0) - (discount ?? 0) - amount).magnitude > Decimal(string: "0.01")! { warnings.append("Item totals and labeled charges do not reconcile; tax may already be included") }
        return Result(rows: rows, total: explicit, evidence: ReceiptEvidence(adapter: profile == nil ? "Generic" : merchant, invoiceNumber: id, subtotal: subtotal, fees: fees, discount: discount, tax: tax, warnings: warnings))
    }
}
