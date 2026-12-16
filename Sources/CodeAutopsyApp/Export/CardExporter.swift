import AppKit
import CodeAutopsyCore
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Renders approved autopsy cards to clean PNG data (zero text metadata) for
/// file export or image-only clipboard copy.
@MainActor
enum CardExporter {
    enum ExportError: LocalizedError {
        case renderFailed
        case writeFailed(String)

        var errorDescription: String? {
            switch self {
            case .renderFailed:
                return "Could not render card image."
            case .writeFailed(let detail):
                return "Could not save PNG: \(detail)"
            }
        }
    }

    static func renderPNG(content: CardContent, hideTabzzMark: Bool) throws -> Data {
        let view = CardView(content: content, hideTabzzMark: hideTabzzMark, showsUnredactedBanner: false)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2.0
        renderer.isOpaque = true

        guard let cgImage = renderer.cgImage else {
            throw ExportError.renderFailed
        }
        let mutableData = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(
            mutableData,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw ExportError.renderFailed
        }
        // Empty properties dictionary ensures no creator/text metadata is written.
        CGImageDestinationAddImage(dest, cgImage, [:] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            throw ExportError.renderFailed
        }
        return mutableData as Data
    }

    static func copyImage(content: CardContent, hideTabzzMark: Bool) throws {
        let data = try renderPNG(content: content, hideTabzzMark: hideTabzzMark)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        guard pasteboard.setData(data, forType: .png) else {
            throw ExportError.renderFailed
        }
    }

    static func defaultFilename(projectName: String, date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let datePart = formatter.string(from: date)
        let cleaned = projectName
            .lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let slug = cleaned.isEmpty ? "card" : String(cleaned.prefix(40))
        return "code-autopsy-\(slug)-\(datePart).png"
    }

    static func savePNG(content: CardContent, hideTabzzMark: Bool) throws -> URL? {
        let data = try renderPNG(content: content, hideTabzzMark: hideTabzzMark)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = defaultFilename(projectName: content.projectName)

        guard panel.runModal() == .OK, let url = panel.url else {
            return nil
        }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            throw ExportError.writeFailed(error.localizedDescription)
        }
    }
}
