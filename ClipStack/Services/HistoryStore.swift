import AppKit
import Foundation
import SQLite3

private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

final class HistoryStore: ObservableObject {
    static let maxEntries = 25

    @Published private(set) var items: [HistoryItem] = []

    private let dbPath: URL
    private let imagesDirectory: URL
    private let thumbnailsDirectory: URL
    private var db: OpaquePointer?

    init(baseDirectory: URL? = nil) {
        let appSupport = baseDirectory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let root = appSupport.appendingPathComponent("ClipStack", isDirectory: true)
        dbPath = root.appendingPathComponent("history.db")
        imagesDirectory = root.appendingPathComponent("images", isDirectory: true)
        thumbnailsDirectory = root.appendingPathComponent("thumbnails", isDirectory: true)

        try? FileManager.default.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: thumbnailsDirectory, withIntermediateDirectories: true)
        openDatabase()
        createTableIfNeeded()
        reload()
    }

    deinit {
        if db != nil {
            sqlite3_close(db)
        }
    }

    func reload() {
        items = fetchAll()
    }

    @discardableResult
    func insertText(_ text: String) -> Bool {
        let hash = ContentHasher.hash(text: text)
        guard !containsHash(hash) else { return false }

        let preview = String(text.prefix(100))
        let now = Date().timeIntervalSince1970
        insertRecord(type: .text, content: text, filePath: nil, preview: preview, hash: hash, createdAt: now)
        enforceLimit()
        reload()
        return true
    }

    @discardableResult
    func insertImage(_ data: Data) -> Bool {
        let hash = ContentHasher.hash(data: data)
        guard !containsHash(hash) else { return false }

        let fileName = UUID().uuidString + ".png"
        let imageURL = imagesDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: imageURL)
        } catch {
            return false
        }

        let thumbName = UUID().uuidString + ".png"
        let thumbURL = thumbnailsDirectory.appendingPathComponent(thumbName)
        if let thumbnail = makeThumbnail(from: data) {
            try? thumbnail.write(to: thumbURL)
        }

        let now = Date().timeIntervalSince1970
        insertRecord(type: .image, content: nil, filePath: imageURL.path, preview: thumbURL.path, hash: hash, createdAt: now)
        enforceLimit()
        reload()
        return true
    }

    func deleteAll() {
        let all = fetchAll()
        for item in all {
            removeFiles(for: item)
        }
        execute("DELETE FROM history;")
        reload()
    }

    func count() -> Int {
        items.count
    }

    func containsHash(_ hash: String) -> Bool {
        items.contains { $0.contentHash == hash }
    }

    // MARK: - SQLite

    private func openDatabase() {
        let directory = dbPath.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        sqlite3_open(dbPath.path, &db)
    }

    private func createTableIfNeeded() {
        execute(
            """
            CREATE TABLE IF NOT EXISTS history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                type TEXT NOT NULL,
                content TEXT,
                file_path TEXT,
                preview TEXT NOT NULL,
                content_hash TEXT NOT NULL,
                created_at REAL NOT NULL
            );
            """
        )
    }

    private func insertRecord(
        type: HistoryItemType,
        content: String?,
        filePath: String?,
        preview: String,
        hash: String,
        createdAt: TimeInterval
    ) {
        let sql = """
            INSERT INTO history (type, content, file_path, preview, content_hash, created_at)
            VALUES (?, ?, ?, ?, ?, ?);
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(statement) }

        sqlite3_bind_text(statement, 1, type.rawValue, -1, sqliteTransient)
        if let content {
            sqlite3_bind_text(statement, 2, content, -1, sqliteTransient)
        } else {
            sqlite3_bind_null(statement, 2)
        }
        if let filePath {
            sqlite3_bind_text(statement, 3, filePath, -1, sqliteTransient)
        } else {
            sqlite3_bind_null(statement, 3)
        }
        sqlite3_bind_text(statement, 4, preview, -1, sqliteTransient)
        sqlite3_bind_text(statement, 5, hash, -1, sqliteTransient)
        sqlite3_bind_double(statement, 6, createdAt)
        sqlite3_step(statement)
    }

    private func fetchAll() -> [HistoryItem] {
        let sql = "SELECT id, type, content, file_path, preview, content_hash, created_at FROM history ORDER BY created_at DESC;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(statement) }

        var results: [HistoryItem] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            let id = sqlite3_column_int64(statement, 0)
            let typeRaw = String(cString: sqlite3_column_text(statement, 1))
            let type = HistoryItemType(rawValue: typeRaw) ?? .text
            let content = sqlite3_column_text(statement, 2).map { String(cString: $0) }
            let filePath = sqlite3_column_text(statement, 3).map { String(cString: $0) }
            let preview = String(cString: sqlite3_column_text(statement, 4))
            let hash = String(cString: sqlite3_column_text(statement, 5))
            let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(statement, 6))
            results.append(
                HistoryItem(
                    id: id,
                    type: type,
                    content: content,
                    filePath: filePath,
                    preview: preview,
                    contentHash: hash,
                    createdAt: createdAt
                )
            )
        }
        return results
    }

    private func deleteOldest() {
        let sql = """
            SELECT id FROM history ORDER BY created_at ASC LIMIT 1;
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(statement) }

        guard sqlite3_step(statement) == SQLITE_ROW else { return }
        let id = sqlite3_column_int64(statement, 0)
        if let item = fetchAll().first(where: { $0.id == id }) {
            removeFiles(for: item)
        }
        execute("DELETE FROM history WHERE id = \(id);")
    }

    private func enforceLimit() {
        while fetchAll().count > Self.maxEntries {
            deleteOldest()
        }
    }

    private func execute(_ sql: String) {
        var errorMessage: UnsafeMutablePointer<CChar>?
        sqlite3_exec(db, sql, nil, nil, &errorMessage)
        if errorMessage != nil {
            sqlite3_free(errorMessage)
        }
    }

    private func removeFiles(for item: HistoryItem) {
        if let filePath = item.filePath {
            try? FileManager.default.removeItem(atPath: filePath)
        }
        if item.type == .image {
            try? FileManager.default.removeItem(atPath: item.preview)
        }
    }

    private func makeThumbnail(from data: Data) -> Data? {
        guard let image = NSImage(data: data) else { return nil }
        let targetSize = NSSize(width: 64, height: 64)
        let newImage = NSImage(size: targetSize)
        newImage.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(in: NSRect(origin: .zero, size: targetSize), from: .zero, operation: .copy, fraction: 1)
        newImage.unlockFocus()
        guard let tiff = newImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff) else {
            return nil
        }
        return bitmap.representation(using: .png, properties: [:])
    }
}
