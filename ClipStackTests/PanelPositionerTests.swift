import AppKit
import XCTest
@testable import ClipStack

final class PanelPositionerTests: XCTestCase {
    func testOriginPrefersAboveAnchor() {
        let size = NSSize(width: 360, height: 200)
        let anchor = NSPoint(x: 500, y: 500)
        let origin = PanelPositioner.origin(for: size, anchor: anchor)
        XCTAssertEqual(origin.x, 500, accuracy: 0.1)
        XCTAssertLessThan(origin.y + size.height + PanelPositioner.offset, anchor.y + 0.1)
    }

    func testPanelHeightRespectsMax() {
        let height = PanelPositioner.panelHeight(itemCount: 100)
        XCTAssertLessThanOrEqual(height, PanelPositioner.maxPanelHeight)
    }

    func testPanelHeightHasMinimum() {
        let height = PanelPositioner.panelHeight(itemCount: 0)
        XCTAssertGreaterThanOrEqual(height, 160)
    }
}
