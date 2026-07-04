import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = HistoryStore()
    private lazy var monitor = PasteboardMonitor(store: store)
    private lazy var pasteService = PasteService(monitor: monitor)
    private lazy var panelController = HistoryPanelController(store: store, pasteService: pasteService)
    private lazy var hotkeyManager = HotkeyManager { [weak self] in
        DebugLog.info("hotkey ⌥V triggered")
        self?.panelController.toggle()
    }
    private let permissionManager = PermissionManager()
    private var permissionGuide: PermissionGuideController?
    private var coreServicesStarted = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        DebugLog.info("applicationWillFinishLaunching")
        terminateDuplicateInstances()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DebugLog.info("applicationDidFinishLaunching")
        NSApp.setActivationPolicy(.accessory)
        permissionManager.registerLoginItem()
        permissionManager.requestAccessibility()
        permissionManager.requestInputMonitoring()
        startCoreServices()
        setupPermissionGuide()
        DebugLog.info("log file: \(DebugLog.logPath())")
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        permissionManager.refresh()
        startCoreServices()
        permissionGuide?.refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        DebugLog.info("applicationWillTerminate")
        hotkeyManager.unregister()
        monitor.stop()
    }

    private func terminateDuplicateInstances() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let current = NSRunningApplication.current
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0 != current }
        if others.isEmpty { return }

        DebugLog.info("found \(others.count) duplicate instance(s), terminating them")
        for app in others {
            app.terminate()
        }
    }

    private func setupPermissionGuide() {
        permissionGuide = PermissionGuideController(permissionManager: permissionManager)
        permissionGuide?.showIfNeeded()
    }

    private func startCoreServices() {
        guard !coreServicesStarted else { return }
        coreServicesStarted = true

        monitor.onHistoryChanged = { [weak self] in
            if self?.panelController.isVisible == true {
                self?.panelController.show()
            }
        }
        monitor.start()
        hotkeyManager.register()
        DebugLog.info("core services started")
        DebugLog.info("accessibility=\(permissionManager.hasAccessibility) inputMonitoring=\(permissionManager.hasInputMonitoring)")
    }
}
