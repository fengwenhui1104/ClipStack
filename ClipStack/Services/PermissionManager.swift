import AppKit
import ApplicationServices
import Foundation
import ServiceManagement

final class PermissionManager: ObservableObject {
    @Published private(set) var hasAccessibility = false
    @Published private(set) var hasInputMonitoring = false

    var allGranted: Bool {
        hasAccessibility && hasInputMonitoring
    }

    /// 剪贴板监听 + Carbon 全局热键不依赖输入监控；自动粘贴需要辅助功能。
    var canUseCoreFeatures: Bool {
        hasAccessibility
    }

    init() {
        refresh()
    }

    func refresh() {
        hasAccessibility = AXIsProcessTrusted()
        if #available(macOS 10.15, *) {
            hasInputMonitoring = CGPreflightListenEventAccess()
        } else {
            hasInputMonitoring = true
        }
    }

    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
        refresh()
    }

    func requestInputMonitoring() {
        if #available(macOS 10.15, *) {
            if !CGPreflightListenEventAccess() {
                CGRequestListenEventAccess()
            }
        }
        refresh()
    }

    func openAccessibilitySettings() {
        openSettings(path: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    func openInputMonitoringSettings() {
        openSettings(path: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
    }

    func registerLoginItem() {
        if #available(macOS 13.0, *) {
            do {
                try SMAppService.mainApp.register()
            } catch {
                NSLog("[ClipStack] login item registration failed: \(error.localizedDescription)")
            }
        }
    }

    private func openSettings(path: String) {
        guard let url = URL(string: path) else { return }
        NSWorkspace.shared.open(url)
    }
}
