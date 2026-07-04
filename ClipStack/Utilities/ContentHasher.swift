import CryptoKit
import Foundation

enum ContentHasher {
    static func hash(text: String) -> String {
        sha256(Data(text.utf8))
    }

    static func hash(data: Data) -> String {
        sha256(data)
    }

    private static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).compactMap { String(format: "%02x", $0) }.joined()
    }
}
