import AppKit
import XCTest
@testable import ClipStack

final class PasteboardContentParserTests: XCTestCase {
    func testTextPasteboardParsedAsText() {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("test-text"))
        pasteboard.clearContents()
        pasteboard.setString("hello world", forType: .string)

        let result = PasteboardContentParser.parse(pasteboard)
        XCTAssertEqual(result, .text("hello world"))
    }

    func testWhitespaceOnlyTextIgnored() {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("test-whitespace"))
        pasteboard.clearContents()
        pasteboard.setString("   ", forType: .string)

        let result = PasteboardContentParser.parse(pasteboard)
        XCTAssertEqual(result, .ignored)
    }

    func testImagePreferredOverText() throws {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("test-image"))
        pasteboard.clearContents()
        let pngData = try makeSolidPNGData()
        pasteboard.setData(pngData, forType: .png)
        pasteboard.setString("caption", forType: .string)

        let result = PasteboardContentParser.parse(pasteboard)
        guard case .image(let data) = result else {
            return XCTFail("Expected image")
        }
        XCTAssertFalse(data.isEmpty)
    }

    func testFileURLWithoutTextOrImageIgnored() {
        let pasteboard = NSPasteboard(name: NSPasteboard.Name("test-file"))
        pasteboard.clearContents()
        pasteboard.setString("file:///tmp/example.txt", forType: .fileURL)

        let result = PasteboardContentParser.parse(pasteboard)
        XCTAssertEqual(result, .ignored)
    }

    private func makeSolidPNGData() throws -> Data {
        let image = NSImage(size: NSSize(width: 4, height: 4))
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(x: 0, y: 0, width: 4, height: 4).fill()
        image.unlockFocus()
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "test", code: 1)
        }
        return png
    }
}
