import XCTest
@testable import Catinder

@MainActor
final class FavoritesViewModelTests: XCTestCase {
    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]
    private let leo = FixtureCatService.cats[2]

    private var directory: URL!
    private var store: FavoritesStore!
    private var viewModel: FavoritesViewModel!

    override func setUp() {
        super.setUp()
        directory = FileManager.default.temporaryDirectory.appending(path: "FavoritesVMTests-\(UUID().uuidString)")
        store = FavoritesStore(fileURL: directory.appending(path: "favorites.json"))
        viewModel = FavoritesViewModel(favoritesStore: store)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    func testEmptyInitially() {
        XCTAssertTrue(viewModel.isEmpty)
        XCTAssertEqual(viewModel.rows, [])
    }

    func testRowsFollowInsertionOrderWithDisplayData() {
        [luna, milo].forEach(store.add)
        XCTAssertFalse(viewModel.isEmpty)
        XCTAssertEqual(viewModel.rows, [
            .init(id: "luna", title: "Luna", subtitle: "Siamese", imageName: "cat.fill"),
            .init(id: "milo", title: "Milo", subtitle: "Tabby", imageName: "cat.fill")
        ])
    }

    func testRemoveDeletesOnlyThatCat() {
        [milo, luna, leo].forEach(store.add)
        viewModel.remove(id: "luna")
        XCTAssertEqual(viewModel.rows.map(\.id), ["milo", "leo"])
        XCTAssertEqual(store.favorites.map(\.id), ["milo", "leo"])
    }

    func testRemovingLastCatMakesItEmpty() {
        store.add(milo)
        viewModel.remove(id: "milo")
        XCTAssertTrue(viewModel.isEmpty)
    }

    func testOnChangeFiresForChangesFromAnyScreen() {
        var changes = 0
        viewModel.onChange = { changes += 1 }
        store.add(milo)          // e.g. saved on discovery
        store.add(milo)          // idempotent: no change, no callback
        viewModel.remove(id: "milo")
        XCTAssertEqual(changes, 2)
    }

    func testIgnoresChangesOfOtherStores() {
        var changes = 0
        viewModel.onChange = { changes += 1 }
        let other = FavoritesStore(fileURL: directory.appending(path: "other.json"))
        other.add(milo)
        XCTAssertEqual(changes, 0)
    }
}
