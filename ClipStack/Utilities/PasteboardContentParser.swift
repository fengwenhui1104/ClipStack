import AppKit

enum ParsedPasteboardContent: Equatable {
    case text(String)
    case image(Data)
    case ignored
}

enum PasteboardContentParser {
    static func parse(_ pasteboard: NSPasteboard = .general) -> ParsedPasteboardContent {
        if let imageData = readImageData(from: pasteboard) {
            return .image(imageData)
        }

        if let string = pasteboard.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
           !string.isEmpty {
            return .text(string)
        }

        return .ignored
    }

    private static func readImageData(from pasteboard: NSPasteboard) -> Data? {
        let types: [NSPasteboard.PasteboardType] = [.png, .tiff]
        for type in types {
            if let data = pasteboard.data(forType: type), !data.isEmpty {
                if type == .tiff, let image = NSImage(data: data), let png = pngData(from: image) {
                    return png
                }
                return data
            }
        }
        return nil
    }

    private static func pngData(from image: NSImage) -> Data? {
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return bitmap.representation(using: .png, properties: [:])
    }
}
