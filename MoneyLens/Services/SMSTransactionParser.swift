import Foundation

struct SMSTransaction {
    var amount: Decimal
    var merchant: String
    var upiRef: String?
    var date: Date?
    var bankName: String?
    var rawText: String

    var isValid: Bool { amount > 0 && merchant != "Unknown" }
}

struct SMSTransactionParser {
    func parse(_ text: String) -> SMSTransaction? {
        let lower = text.lowercased()
        guard isDebitMessage(lower),
              let amount = extractAmount(text) else {
            return nil
        }

        return SMSTransaction(
            amount: amount,
            merchant: extractMerchant(text) ?? "Unknown",
            upiRef: extractUPIRef(text),
            date: extractDate(text),
            bankName: extractBankName(lower),
            rawText: text
        )
    }

    private func isDebitMessage(_ lower: String) -> Bool {
        let debitWords = [
            "debited", "debit", "has been debited", "paid", "payment of", "you paid",
            "sent to", "transferred to", "purchase of", "spent"
        ]
        guard debitWords.contains(where: { lower.contains($0) }) else { return false }

        let excludeWords = [
            "otp", "one time password", "cashback", "offer", "reward", "expire",
            "subscription alert", "auto-debit mandate", "nach mandate"
        ]
        return !excludeWords.contains(where: { lower.contains($0) })
    }

    private func extractAmount(_ text: String) -> Decimal? {
        let patterns = [
            #"(?:Rs\.?|INR|₹)\s*([0-9,]+(?:\.[0-9]{1,2})?)"#,
            #"([0-9,]+(?:\.[0-9]{1,2})?)\s*(?:Rs\.?|INR)"#,
            #"amount\s+(?:of\s+)?(?:Rs\.?|INR|₹)?\s*([0-9,]+(?:\.[0-9]{1,2})?)"#
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { continue }
            let matches = regex.matches(in: text, range: NSRange(text.startIndex..., in: text))
            let amounts = matches.compactMap { match -> Decimal? in
                guard let range = Range(match.range(at: 1), in: text) else { return nil }
                let raw = String(text[range]).replacingOccurrences(of: ",", with: "")
                guard let amount = Decimal(string: raw), amount > 9 else { return nil }
                return amount
            }
            if let best = amounts.max() { return best }
        }
        return nil
    }

    private func extractMerchant(_ text: String) -> String? {
        let toPatterns = [
            #"(?:to|towards|payee:?)\s+([A-Za-z][A-Za-z0-9\s&.'@-]{2,50})(?:\s+via|\s+on|\s+ref|\s+is|\.|$)"#,
            #"UPI\s+[a-z\s]*to\s+([A-Za-z][A-Za-z0-9\s&.@-]{2,40})"#
        ]

        for pattern in toPatterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  let range = Range(match.range(at: 1), in: text) else {
                continue
            }

            var name = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if let atIndex = name.firstIndex(of: "@") {
                name = String(name[..<atIndex])
            }
            if let known = normaliseMerchantName(name) {
                return known
            }
            if (3...40).contains(name.count) {
                return name
            }
        }

        let lower = text.lowercased()
        let knownMerchants: [(String, [String])] = [
            ("Swiggy", ["swiggy"]),
            ("Zomato", ["zomato", "eternal"]),
            ("Blinkit", ["blinkit", "blink commerce"]),
            ("Amazon", ["amazon"]),
            ("Zepto", ["zepto"]),
            ("BigBasket", ["bigbasket", "big basket"]),
            ("Myntra", ["myntra"]),
            ("Nykaa", ["nykaa"]),
            ("CRED", ["cred"]),
            ("Uber", ["uber"]),
            ("Ola", ["ola cabs", "olacabs"]),
            ("Rapido", ["rapido"]),
            ("Netflix", ["netflix"]),
            ("Spotify", ["spotify"]),
            ("PhonePe", ["phonepe"]),
            ("Paytm", ["paytm"])
        ]

        return knownMerchants.first(where: { _, keys in
            keys.contains(where: { lower.contains($0) })
        })?.0
    }

    private func normaliseMerchantName(_ raw: String) -> String? {
        let lower = raw.lowercased()
        if lower.contains("swiggy") { return "Swiggy" }
        if lower.contains("zomato") { return "Zomato" }
        if lower.contains("blinkit") { return "Blinkit" }
        if lower.contains("amazon") { return "Amazon" }
        if lower.contains("zepto") { return "Zepto" }
        if lower.contains("bigbasket") { return "BigBasket" }
        if lower.contains("myntra") { return "Myntra" }
        if lower.contains("nykaa") { return "Nykaa" }
        if lower.contains("cred") { return "CRED" }
        if lower.contains("uber") { return "Uber" }
        if lower.contains("rapido") { return "Rapido" }
        return nil
    }

    private func extractUPIRef(_ text: String) -> String? {
        let pattern = #"(?:UPI\s+Ref(?:erence)?|Ref(?:erence)?\s+No\.?|Txn\s+(?:ID|No\.?)|Transaction\s+(?:ID|No\.?))[:\s#]*([0-9]{8,20})"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private func extractDate(_ text: String) -> Date? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        return detector?
            .matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap(\.date)
            .first
    }

    private func extractBankName(_ lower: String) -> String? {
        let banks: [(String, [String])] = [
            ("HDFC Bank", ["hdfc"]),
            ("SBI", ["sbi", "state bank"]),
            ("ICICI Bank", ["icici"]),
            ("Axis Bank", ["axis"]),
            ("Kotak Bank", ["kotak", "kmb"]),
            ("Yes Bank", ["yes bank"]),
            ("IDFC First Bank", ["idfc"]),
            ("Paytm Payments Bank", ["paytm bank"]),
            ("Federal Bank", ["federal bank"]),
            ("IndusInd Bank", ["indusind"])
        ]

        return banks.first(where: { _, signals in
            signals.contains(where: { lower.contains($0) })
        })?.0
    }
}

