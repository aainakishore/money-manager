import Foundation

struct CASHolding: Identifiable, Hashable {
    let id = UUID()
    var schemeName: String
    var folio: String
    var units: Decimal
    var nav: Decimal
    var value: Decimal
}

struct CASPortfolioParser {
    func parse(_ text: String) -> [CASHolding] {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // Heuristic parser for copied CAS text rows:
        // Scheme Name | Folio | Units | NAV | Current Value
        let numberPattern = #"([0-9,]+(?:\.[0-9]{1,4})?)"#
        let regex = try? NSRegularExpression(pattern: numberPattern)

        return lines.compactMap { line in
            guard let regex else { return nil }
            let matches = regex.matches(in: line, range: NSRange(line.startIndex..., in: line))
            guard matches.count >= 3 else { return nil }

            let values: [Decimal] = matches.compactMap { match in
                guard let range = Range(match.range(at: 1), in: line) else { return nil }
                let raw = String(line[range]).replacingOccurrences(of: ",", with: "")
                return Decimal(string: raw)
            }
            guard values.count >= 3 else { return nil }

            let units = values[0]
            let nav = values[1]
            let value = values[2]
            guard value > 0 else { return nil }

            let folio = extractFolio(from: line)
            let scheme = extractScheme(from: line, folio: folio)
            guard scheme.count > 3 else { return nil }

            return CASHolding(
                schemeName: scheme,
                folio: folio,
                units: units,
                nav: nav,
                value: value
            )
        }
    }

    private func extractFolio(from line: String) -> String {
        if let range = line.range(of: #"folio[:\s-]*([A-Za-z0-9/-]+)"#, options: [.regularExpression, .caseInsensitive]) {
            return String(line[range])
                .replacingOccurrences(of: #"(?i)folio[:\s-]*"#, with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespaces)
        }
        return "Unknown"
    }

    private func extractScheme(from line: String, folio: String) -> String {
        var scheme = line
        if folio != "Unknown" {
            scheme = scheme.replacingOccurrences(of: folio, with: "")
        }
        scheme = scheme.replacingOccurrences(of: #"[0-9,]+(?:\.[0-9]{1,4})?"#, with: "", options: .regularExpression)
        scheme = scheme.replacingOccurrences(of: #"(?i)folio[:\s-]*"#, with: "", options: .regularExpression)
        scheme = scheme.replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
        return scheme.trimmingCharacters(in: CharacterSet(charactersIn: "-| "))
    }
}

