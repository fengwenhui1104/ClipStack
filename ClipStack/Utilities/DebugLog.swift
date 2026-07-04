import Foundation
import os

enum DebugLog {
    private static let logger = Logger(subsystem: "com.clipstack.app", category: "main")
    private static let logURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            .appendingPathComponent("ClipStack", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("startup.log")
    }()

    static func info(_ message: String) {
        let line = "[\(timestamp())] \(message)"
        logger.info("\(message, privacy: .public)")
        print(line)
        fflush(stdout)
        appendToFile(line)
    }

    static func logPath() -> String {
        logURL.path
    }

    private static func appendToFile(_ line: String) {
        let text = line + "\n"
        if FileManager.default.fileExists(atPath: logURL.path) {
            if let handle = try? FileHandle(forWritingTo: logURL) {
                handle.seekToEndOfFile()
                handle.write(text.data(using: .utf8)!)
                try? handle.close()
            }
        } else {
            try? text.write(to: logURL, atomically: true, encoding: .utf8)
        }
    }

    private static func timestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: Date())
    }
}
