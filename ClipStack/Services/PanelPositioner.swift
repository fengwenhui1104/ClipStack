import AppKit

enum PanelPositioner {
    static let panelWidth: CGFloat = 360
    static let maxPanelHeight: CGFloat = 420
    static let offset: CGFloat = 8

    static func origin(for panelSize: NSSize, anchor: NSPoint) -> NSPoint {
        let screen = screenForPoint(anchor) ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero

        var x = anchor.x
        var y = anchor.y - panelSize.height - offset

        if y < visible.minY {
            y = anchor.y + offset
        }

        if x + panelSize.width > visible.maxX {
            x = visible.maxX - panelSize.width
        }
        if x < visible.minX {
            x = visible.minX
        }

        if y + panelSize.height > visible.maxY {
            y = visible.maxY - panelSize.height
        }
        if y < visible.minY {
            y = visible.minY
        }

        return NSPoint(x: x, y: y)
    }

    static func panelHeight(itemCount: Int) -> CGFloat {
        let headerHeight: CGFloat = 52
        let rowHeight: CGFloat = 88
        let minHeight: CGFloat = 160
        let contentHeight = headerHeight + CGFloat(max(itemCount, 1)) * rowHeight
        return min(max(contentHeight, minHeight), maxPanelHeight)
    }

    private static func screenForPoint(_ point: NSPoint) -> NSScreen? {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main
    }
}
