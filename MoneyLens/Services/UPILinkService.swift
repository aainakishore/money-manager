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
            case .anyUPI: return "Any UPI app"
            case .gpay: return "Google Pay"
            }
        }

        var schemePrefix: String {
            switch self {
            case .anyUPI: return "upi://pay"
            case .gpay: return "tez://upi/pay"
            }
        }
    }

    func parse(upiLink: String) -> UPIParsedLink? {
        guard let components = URLComponents(string: upiLink),
              let query = components.queryItems else { return nil }

        let pa = query.first(where: { $0.name == "pa" })?.value?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let payeeAddress = pa, !payeeAddress.isEmpty else { return nil }

        let name = query.first(where: { $0.name == "pn" })?.value
        let amountRaw = query.first(where: { $0.name == "am" })?.value
        let note = query.first(where: { $0.name == "tn" })?.value
        let ref = query.first(where: { $0.name == "tr" })?.value

        return UPIParsedLink(
            payeeAddress: payeeAddress,
            payeeName: name,
            amount: amountRaw.flatMap { Decimal(string: $0, locale: Locale(identifier: "en_US_POSIX")) },
            note: note,
            transactionRef: ref
        )
    }

    func buildOpenURL(from upiLink: String, targetApp: TargetApp) -> URL? {
        guard let components = URLComponents(string: upiLink),
              let query = components.percentEncodedQuery else {
            return nil
        }
        let prefixed = targetApp.schemePrefix + "?" + query
        return URL(string: prefixed)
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

