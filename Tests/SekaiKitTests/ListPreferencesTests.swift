import XCTest
@testable import SekaiKit

final class ListPreferencesTests: XCTestCase {
    func testReopenClearAndScopeIsolation() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func open(_ scope: String) -> ListPreferences { .init(scope: scope, defaults: defaults) }
        let keys = Song.filterKeys
        var filter = SekaiFilter(forKeys: keys)
        filter[Song.levelFilterKey.id] = [32]
        open("songs").save(filter)
        let sorter = SekaiSorter(keyword: .level(for: .append), direction: .ascending)
        open("songs").save(sorter)
        XCTAssertEqual(open("songs").filter(for: keys), filter)
        XCTAssertEqual(open("songs").sorter(for: Song.applicableSortingTypes, fallback: .init()), sorter)
        XCTAssertEqual(open("songs").sorter(for: [.id], fallback: .init()), .init())
        let cleared = SekaiFilter(forKeys: keys)
        XCTAssertEqual(open("selector").filter(for: keys), cleared)
        open("songs").save(cleared)
        XCTAssertEqual(open("songs").filter(for: keys), cleared)
        XCTAssertEqual(open("songs").sorter(for: Song.applicableSortingTypes, fallback: .init()), sorter)
    }
}
