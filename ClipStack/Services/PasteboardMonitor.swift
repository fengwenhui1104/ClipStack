import AppKit
import Foundation

final class PasteboardMonitor {
    private let store: HistoryStore
    private var timer: Timer?
    private var lastChangeCount: Int
    private var isPaused = false

    var onHistoryChanged: (() -> Void)?

    init(store: HistoryStore) {
        self.store = store
        self.lastChangeCount = NSPasteboard.general.changeCount
    }

    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func pause() {
        isPaused = true
        lastChangeCount = NSPasteboard.general.changeCount
    }

    func resume() {
        isPaused = false
        lastChangeCount = NSPasteboard.general.changeCount
    }

    private func poll() {
        guard !isPaused else { return }
        let pasteboard = NSPasteboard.general
        let changeCount = pasteboard.changeCount
        guard changeCount != lastChangeCount else { return }
        lastChangeCount = changeCount

        switch PasteboardContentParser.parse(pasteboard) {
        case .text(let text):
            if store.insertText(text) {
                onHistoryChanged?()
            }
        case .image(let data):
            if store.insertImage(data) {
                onHistoryChanged?()
            }
        case .ignored:
            break
        }
    }
}
