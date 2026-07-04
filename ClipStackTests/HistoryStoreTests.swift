import AppKit
import XCTest
@testable import ClipStack

final class HistoryStoreTests: XCTestCase {
    private var tempDirectory: URL!
    private var store: HistoryStore!

    override func setUp() {
        super.setUp()
        tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        store = HistoryStore(baseDirectory: tempDirectory)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDirectory)
        store = nil
        tempDirectory = nil
        super.tearDown()
    }

    func testInsertTextCreatesEntry() {
        XCTAssertTrue(store.insertText("hello"))
        XCTAssertEqual(store.count(), 1)
        XCTAssertEqual(store.items.first?.content, "hello")
        XCTAssertEqual(store.items.first?.type, .text)
    }

    func testDuplicateTextIsIgnored() {
        XCTAssertTrue(store.insertText("duplicate"))
        XCTAssertFalse(store.insertText("duplicate"))
        XCTAssertEqual(store.count(), 1)
    }

    func testMaxEntriesEnforced() {
        for index in 0..<30 {
            _ = store.insertText("item-\(index)")
        }
        XCTAssertEqual(store.count(), HistoryStore.maxEntries)
        XCTAssertEqual(store.items.first?.content, "item-29")
        XCTAssertEqual(store.items.last?.content, "item-5")
    }

    func testDeleteAllRemovesEntries() {
        _ = store.insertText("a")
        _ = store.insertText("b")
        store.deleteAll()
        XCTAssertEqual(store.count(), 0)
    }

    func testInsertImageCreatesFiles() throws {
        let pngData = try makeSolidPNGData()
        XCTAssertTrue(store.insertImage(pngData))
        XCTAssertEqual(store.count(), 1)
        XCTAssertEqual(store.items.first?.type, .image)
        XCTAssertNotNil(store.items.first?.filePath)
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.items.first!.filePath!))
    }

    func testPersistenceAcrossReload() {
        _ = store.insertText("persist-me")
        store.reload()
        XCTAssertEqual(store.items.first?.content, "persist-me")
    }

    private func makeSolidPNGData() throws -> Data {
        let image = NSImage(size: NSSize(width: 8, height: 8))
        image.lockFocus()
        NSColor.red.setFill()
        NSRect(x: 0, y: 0, width: 8, height: 8).fill()
        image.unlockFocus()
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "test", code: 1)
        }
        return png
    }
}
