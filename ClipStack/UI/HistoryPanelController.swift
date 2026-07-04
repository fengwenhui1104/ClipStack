import AppKit
import SwiftUI

final class HistoryPanelController {
    private let store: HistoryStore
    private let pasteService: PasteService
    private let panel: NSPanel
    private var selectedIndex = 0
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var hostingView: NSHostingView<AnyView>?

    var isVisible: Bool {
        panel.isVisible
    }

    init(store: HistoryStore, pasteService: PasteService) {
        self.store = store
        self.pasteService = pasteService

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: PanelPositioner.panelWidth, height: PanelPositioner.maxPanelHeight),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        rebuildContentView()
    }

    func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        store.reload()
        selectedIndex = 0
        updatePanelFrame()
        rebuildContentView()
        panel.orderFrontRegardless()
        installKeyboardMonitors()
    }

    func hide() {
        panel.orderOut(nil)
        removeKeyboardMonitors()
    }

    private func updatePanelFrame() {
        let height = PanelPositioner.panelHeight(itemCount: max(store.items.count, 1))
        let size = NSSize(width: PanelPositioner.panelWidth, height: height)
        let origin = PanelPositioner.origin(for: size, anchor: NSEvent.mouseLocation)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
    }

    private func rebuildContentView() {
        let binding = Binding<Int>(
            get: { [weak self] in self?.selectedIndex ?? 0 },
            set: { [weak self] in self?.selectedIndex = $0 }
        )

        let root = AnyView(
            HistoryPanelView(
                store: store,
                selectedIndex: binding,
                onPaste: { [weak self] item in
                    self?.pasteAndHide(item)
                },
                onClearAll: { [weak self] in
                    self?.store.deleteAll()
                    self?.rebuildContentView()
                },
                onClose: { [weak self] in
                    self?.hide()
                }
            )
        )

        if let hostingView {
            hostingView.rootView = root
        } else {
            let view = NSHostingView(rootView: root)
            panel.contentView = view
            hostingView = view
        }
    }

    private func pasteAndHide(_ item: HistoryItem) {
        hide()
        pasteService.paste(item: item)
    }

    private func installKeyboardMonitors() {
        removeKeyboardMonitors()

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            self?.handleKeyEvent(event) ?? event
        }

        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.keyDown]) { [weak self] event in
            _ = self?.handleKeyEvent(event)
        }
    }

    private func removeKeyboardMonitors() {
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
            self.localMonitor = nil
        }
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
            self.globalMonitor = nil
        }
    }

    @discardableResult
    private func handleKeyEvent(_ event: NSEvent) -> NSEvent? {
        guard isVisible else { return event }

        switch event.keyCode {
        case 126: // up
            if !store.items.isEmpty {
                selectedIndex = max(0, selectedIndex - 1)
                rebuildContentView()
            }
            return nil
        case 125: // down
            if !store.items.isEmpty {
                selectedIndex = min(store.items.count - 1, selectedIndex + 1)
                rebuildContentView()
            }
            return nil
        case 36: // return
            if store.items.indices.contains(selectedIndex) {
                pasteAndHide(store.items[selectedIndex])
            }
            return nil
        case 53: // esc
            hide()
            return nil
        default:
            return event
        }
    }
}

final class PermissionGuideController {
    private var window: NSWindow?
    private let permissionManager: PermissionManager

    init(permissionManager: PermissionManager) {
        self.permissionManager = permissionManager
    }

    func showIfNeeded() {
        if permissionManager.allGranted {
            dismiss()
            return
        }
        presentWindow()
    }

    func refresh() {
        permissionManager.refresh()
        if permissionManager.allGranted {
            dismiss()
        } else if window == nil {
            presentWindow()
        }
    }

    private func presentWindow() {
        if window != nil {
            window?.makeKeyAndOrderFront(nil)
            return
        }

        let view = PermissionGuideView(permissionManager: permissionManager) { [weak self] in
            self?.dismiss()
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 380),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "ClipStack 权限引导"
        window.center()
        window.contentView = NSHostingView(rootView: view)
        window.isReleasedWhenClosed = false
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func dismiss() {
        window?.close()
        window = nil
    }
}
