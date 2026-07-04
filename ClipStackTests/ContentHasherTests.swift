import XCTest
@testable import ClipStack

final class ContentHasherTests: XCTestCase {
    func testSameTextProducesSameHash() {
        XCTAssertEqual(ContentHasher.hash(text: "abc"), ContentHasher.hash(text: "abc"))
    }

    func testDifferentTextProducesDifferentHash() {
        XCTAssertNotEqual(ContentHasher.hash(text: "abc"), ContentHasher.hash(text: "abd"))
    }
}
