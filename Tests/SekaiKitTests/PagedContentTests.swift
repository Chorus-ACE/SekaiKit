import XCTest
import SekaiKit

final class PagedContentTests: XCTestCase {
    private struct Page: PagedContent {
        let total: Int
        let currentOffset: Int
        let content: [Int]
        let pageCapacity = 20
    }

    func testFullPartialAndEmptyPages() {
        let second = Page(total: 100, currentOffset: 20, content: Array(20..<40))
        XCTAssertEqual(second.currentPage, 2)
        XCTAssertEqual(second.pageCount, 5)
        let last = Page(total: 101, currentOffset: 100, content: [100])
        XCTAssertEqual(last.currentPage, 6)
        XCTAssertEqual(last.pageCount, 6)
        XCTAssertEqual(last.nextOffset, 101)
        XCTAssertFalse(last.hasMore)
        let stalled = Page(total: 42, currentOffset: 20, content: [])
        XCTAssertFalse(stalled.hasMore)
        let empty = Page(total: 0, currentOffset: 0, content: [])
        XCTAssertEqual(empty.pageCount, 0)
        XCTAssertEqual(empty.currentPage, 0)
    }
}
