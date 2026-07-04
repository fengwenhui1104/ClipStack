import AppKit
import ApplicationServices
import Carbon
import Foundation

final class PasteService {
    private let monitor: PasteboardMonitor

    init(monitor: PasteboardMonitor) {
        self.monitor = monitor
    }

    func paste(item: HistoryItem) {
        monitor.pause()
        writeToPasteboard(item)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            self?.simulateCommandV()
            self?.monitor.resume()
        }
    }

    func writeToPasteboard(_ item: HistoryItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch item.type {
        case .text:
            if let content = item.content {
                pasteboard.setString(content, forType: .string)
            }
        case .image:
            if let filePath = item.filePath,
               let data = FileManager.default.contents(atPath: filePath) {
                pasteboard.setData(data, forType: .png)
            }
        }
    }

    func simulateCommandV() {
        guard AXIsProcessTrusted() else { return }
        let source = CGEventSource(stateID: .hidSystemState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true)
        keyDown?.flags = .maskCommand
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
