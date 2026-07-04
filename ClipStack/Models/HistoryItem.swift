import Foundation

enum HistoryItemType: String, Codable, Equatable {
    case text
    case image
}

struct HistoryItem: Identifiable, Equatable {
    let id: Int64
    let type: HistoryItemType
    let content: String?
    let filePath: String?
    let preview: String
    let contentHash: String
    let createdAt: Date

    var displayText: String {
        switch type {
        case .text:
            return content ?? preview
        case .image:
            return "图片"
        }
    }
}
