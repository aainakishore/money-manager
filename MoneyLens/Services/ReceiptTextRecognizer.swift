import Foundation
import UIKit
import Vision
import PDFKit
import ImageIO

enum ReceiptTextRecognizer {
    static func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else { throw ReceiptTextRecognizerError.invalidImage }
        let orientation: CGImagePropertyOrientation
        switch image.imageOrientation {
        case .up: orientation = .up
        case .down: orientation = .down
        case .left: orientation = .left
        case .right: orientation = .right
        case .upMirrored: orientation = .upMirrored
        case .downMirrored: orientation = .downMirrored
        case .leftMirrored: orientation = .leftMirrored
        case .rightMirrored: orientation = .rightMirrored
        @unknown default: orientation = .up
        }
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let request = VNRecognizeTextRequest()
                    request.recognitionLevel = .accurate
                    request.usesLanguageCorrection = true
                    try VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:]).perform([request])
                    let observations = request.results ?? []
                    let sorted = observations.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
                    var rows: [[VNRecognizedTextObservation]] = []
                    for observation in sorted {
                        if let index = rows.firstIndex(where: { row in
                            guard let first = row.first else { return false }
                            return abs(first.boundingBox.midY - observation.boundingBox.midY) < min(first.boundingBox.height, observation.boundingBox.height) * 0.5
                        }) {
                            rows[index].append(observation)
                        } else {
                            rows.append([observation])
                        }
                    }
                    let text = rows.map { row in
                        row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
                            .compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
                    }.joined(separator: "\n")
                    continuation.resume(returning: text)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    @MainActor
    static func recognizePDF(at url: URL) async throws -> String {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        guard let pdf = PDFDocument(url: url), !pdf.isLocked, pdf.pageCount > 0 else {
            throw ReceiptTextRecognizerError.invalidPDF
        }
        guard pdf.pageCount <= 40 else { throw ReceiptTextRecognizerError.tooManyPages }
        var pages: [String] = []
        for index in 0..<pdf.pageCount {
            try Task.checkCancellation()
            guard let page = pdf.page(at: index) else { continue }
            let embedded = page.string ?? ""
            if embedded.filter({ !$0.isWhitespace }).count >= 25 {
                pages.append(embedded)
            } else {
                let bounds = page.bounds(for: .mediaBox)
                guard bounds.width > 0, bounds.height > 0 else { continue }
                let scale = min(2.5, 2400 / max(bounds.width, bounds.height))
                let thumbnail = page.thumbnail(of: CGSize(width: bounds.width * scale, height: bounds.height * scale), for: .mediaBox)
                pages.append(try await recognizeText(in: thumbnail))
            }
        }
        return pages.joined(separator: "\n")
    }
}

enum ReceiptTextRecognizerError: LocalizedError {
    case invalidImage, invalidPDF, tooManyPages
    var errorDescription: String? {
        switch self {
        case .invalidImage: return "This image could not be read."
        case .invalidPDF: return "This PDF is unreadable or password protected."
        case .tooManyPages: return "Choose a receipt PDF with at most 40 pages."
        }
    }
}
