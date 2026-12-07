import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import UIKit

struct UPIParsedLink {
    var payeeAddress: String
    var payeeName: String?
    var amount: Decimal?
    var note: String?
    var transactionRef: String?
}

struct UPILinkService {
    enum TargetApp: String, CaseIterable, Identifiable {
        case anyUPI
        case gpay

        var id: String { rawValue }

        var title: String {
            switch self {
            case .anyUPI: return "Compatible UPI app"
            case .gpay: return "Google Pay"
            }
        }

        var schemePrefix: String {
            switch self {
            case .anyUPI: return "upi://pay"
            case .gpay: return "gpay://upi/pay"
            }
        }
    }

    func parse(upiLink: String) -> UPIParsedLink? {
        guard let components = URLComponents(string: upiLink),
              components.scheme?.lowercased() == "upi", components.host?.lowercased() == "pay",
              let query = components.queryItems else { return nil }

        let pa = query.first(where: { $0.name == "pa" })?.value?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let payeeAddress = pa, isPayeeID(payeeAddress) else { return nil }

        let name = query.first(where: { $0.name == "pn" })?.value
        let amountRaw = query.first(where: { $0.name == "am" })?.value
        let note = query.first(where: { $0.name == "tn" })?.value
        let ref = query.first(where: { $0.name == "tr" })?.value
        let amount = amountRaw.flatMap(Self.paymentAmount)
        if let amountRaw, amountRaw.contains(",") || amount == nil { return nil }
        let requiredUniqueNames = query.map(\.name).filter { ["pa", "am", "cu"].contains($0) }
        guard requiredUniqueNames.count == Set(requiredUniqueNames).count else { return nil }
        if let currency = query.first(where: { $0.name == "cu" }), currency.value != "INR" { return nil }

        return UPIParsedLink(
            payeeAddress: payeeAddress,
            payeeName: name,
            amount: amount,
            note: note,
            transactionRef: ref
        )
    }

    static func paymentAmount(_ text: String) -> Decimal? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        guard value.range(of: #"^[0-9]+(?:\.[0-9]{1,2})?$"#, options: .regularExpression) != nil,
              let amount = Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")),
              !amount.isNaN, amount > 0 else { return nil }
        return amount
    }

    private func isPayeeID(_ address: String) -> Bool {
        address.range(of: #"^[A-Za-z0-9._-]+@[A-Za-z0-9._-]+$"#, options: .regularExpression) != nil
    }

    func paymentLink(from input: String) -> String? {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if parse(upiLink: value) != nil { return value }
        guard isPayeeID(value) else { return nil }
        var components = URLComponents()
        components.scheme = "upi"
        components.host = "pay"
        components.queryItems = [URLQueryItem(name: "pa", value: value)]
        return components.string
    }

    func buildOpenURL(from upiLink: String, amount: Decimal, targetApp: TargetApp) -> URL? {
        guard let parsed = parse(upiLink: upiLink),
              var components = URLComponents(string: upiLink),
              let query = components.percentEncodedQuery else {
            return nil
        }
        if let fixedAmount = parsed.amount, amount != fixedAmount { return nil }
        guard var items = components.queryItems else { return nil }
        if items.contains(where: { $0.name == "sign" }) {
            guard parsed.amount != nil else { return nil }
            return URL(string: targetApp.schemePrefix + "?" + query)
        }
        if parsed.amount == nil {
            items.append(URLQueryItem(name: "am", value: NSDecimalNumber(decimal: amount).stringValue))
        }
        if !items.contains(where: { $0.name == "cu" }) { items.append(URLQueryItem(name: "cu", value: "INR")) }
        if !items.contains(where: { $0.name == "pn" }) { items.append(URLQueryItem(name: "pn", value: parsed.payeeAddress)) }
        if !items.contains(where: { $0.name == "tr" }) {
            items.append(URLQueryItem(name: "tr", value: UUID().uuidString.replacingOccurrences(of: "-", with: "")))
        }
        components.queryItems = items
        guard let updated = components.percentEncodedQuery else { return nil }
        return URL(string: targetApp.schemePrefix + "?" + updated)
    }

    func extractUPILink(from image: UIImage) -> String? {
        guard let ciImage = CIImage(image: image) else { return nil }
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: CIContext(),
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        let features = detector?.features(in: ciImage) ?? []

        for feature in features {
            guard let qr = feature as? CIQRCodeFeature,
                  let message = qr.messageString else { continue }
            if message.lowercased().hasPrefix("upi://pay") {
                return message
            }
        }
        return nil
    }
}

