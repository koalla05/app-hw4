import XCTest
@testable import Catinder

/// Controllable `CatService` for unit tests: each request suspends until the test resolves it.
@MainActor
final class StubCatService: CatService {
    private(set) var requestedBreeds: [String?] = []
    private var pending: [CheckedContinuation<Cat, Error>] = []

    var callCount: Int { requestedBreeds.count }
    var pendingCount: Int { pending.count }

    func nextCat(breedID: String?) async throws -> Cat {
        requestedBreeds.append(breedID)
        return try await withCheckedThrowingContinuation { pending.append($0) }
    }

    func succeed(with cat: Cat) { pending.removeFirst().resume(returning: cat) }
    func fail() { pending.removeFirst().resume(throwing: FixtureFailure.unavailable) }
}

@MainActor
final class DiscoveryViewModelTests: XCTestCase {
    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]

    private var service: StubCatService!
    private var store: FavoritesStore!
    private var filterStore: BreedFilterStore!
    private var viewModel: DiscoveryViewModel!
    private var storeDirectory: URL!

    override func setUp() {
        super.setUp()
        storeDirectory = FileManager.default.temporaryDirectory.appending(path: "DiscoveryVMTests-\(UUID().uuidString)")
        service = StubCatService()
        store = FavoritesStore(fileURL: storeDirectory.appending(path: "favorites.json"))
        filterStore = BreedFilterStore(fileURL: storeDirectory.appending(path: "breedFilter.txt"))
        viewModel = DiscoveryViewModel(service: service, favoritesStore: store, filterStore: filterStore)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: storeDirectory)
        super.tearDown()
    }

    /// Lets the view model's request task run until it is suspended in the stub or finished.
    private func waitUntil(_ condition: @autoclosure () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(for: .milliseconds(5))
        }
        XCTAssertTrue(condition(), "Timed out waiting for condition", file: file, line: line)
    }

    func testStartShowsLoadingThenLoadedCat() async {
        viewModel.start()
        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertTrue(viewModel.isLoading)
        await waitUntil(self.service.pendingCount == 1)

        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertEqual(viewModel.displayedCat, milo)
    }

    func testStartIsOnlyEffectiveOnce() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))

        viewModel.start()
        XCTAssertEqual(service.callCount, 1)
    }

    func testOnlyOneRequestInFlight() async {
        viewModel.start()
        viewModel.next()
        viewModel.retry()
        await waitUntil(self.service.pendingCount == 1)
        XCTAssertEqual(service.callCount, 1)
    }

    func testFailureThenRetryUsesSameServiceAndRecovers() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.fail()
        await waitUntil(self.viewModel.state == .failed)
        XCTAssertNil(viewModel.displayedCat)

        viewModel.retry()
        XCTAssertEqual(viewModel.state, .loading)
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))
        XCTAssertEqual(service.callCount, 2)
    }

    func testNextReplacesDisplayedCat() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))

        viewModel.next()
        XCTAssertNil(viewModel.displayedCat, "Cat is hidden while the next request is pending")
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: luna)
        await waitUntil(self.viewModel.state == .loaded(self.luna))
    }

    func testRequestsUseAllBreedsByDefault() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        XCTAssertEqual(service.requestedBreeds, [nil])
    }

    func testFavoriteSavesDisplayedCatOnce() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))

        XCTAssertFalse(viewModel.isDisplayedCatFavorite)
        viewModel.favorite()
        viewModel.favorite()
        XCTAssertEqual(store.favorites, [milo])
        XCTAssertTrue(viewModel.isDisplayedCatFavorite)
    }

    func testFavoriteDoesNothingWhileLoadingOrFailed() async {
        viewModel.start()
        viewModel.favorite()
        await waitUntil(self.service.pendingCount == 1)
        service.fail()
        await waitUntil(self.viewModel.state == .failed)
        viewModel.favorite()
        XCTAssertEqual(store.favorites, [])
    }

    func testFavoritesChangesAreReported() async {
        var changes = 0
        viewModel.onFavoritesChange = { changes += 1 }
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))

        viewModel.favorite()
        XCTAssertEqual(changes, 1)
        store.remove(id: "milo")   // e.g. removed on the favorites screen
        XCTAssertEqual(changes, 2)
        XCTAssertFalse(viewModel.isDisplayedCatFavorite)
    }

    func testStateChangesAreReported() async {
        var states: [DiscoveryViewModel.State] = []
        viewModel.onStateChange = { states.append($0) }
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(states.count == 2)
        XCTAssertEqual(states, [.loading, .loaded(milo)])
    }

    // MARK: - Bonus: breed filter

    private let leo = FixtureCatService.cats[2]

    func testDefaultFilterIsAll() {
        XCTAssertEqual(viewModel.filter, .all)
    }

    func testSelectFilterRequestsWithBreedAndPersists() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))

        viewModel.selectFilter(.siamese)
        XCTAssertEqual(viewModel.filter, .siamese)
        XCTAssertEqual(viewModel.state, .loading)
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: luna)
        await waitUntil(self.viewModel.state == .loaded(self.luna))

        XCTAssertEqual(service.requestedBreeds, [nil, "siamese"])
        XCTAssertEqual(BreedFilterStore(fileURL: storeDirectory.appending(path: "breedFilter.txt")).filter, .siamese)
    }

    func testNextAndRetryUseActiveFilter() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))

        viewModel.selectFilter(.tabby)
        await waitUntil(self.service.pendingCount == 1)
        service.fail()
        await waitUntil(self.viewModel.state == .failed)
        viewModel.retry()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: leo)
        await waitUntil(self.viewModel.state == .loaded(self.leo))
        viewModel.next()
        await waitUntil(self.service.pendingCount == 1)

        XCTAssertEqual(service.requestedBreeds, [nil, "tabby", "tabby", "tabby"])
    }

    func testStartUsesPersistedFilter() async {
        filterStore.save(.tabby)
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        XCTAssertEqual(service.requestedBreeds, ["tabby"])
    }

    func testSelectingFilterWhileLoadingReplacesPendingRequest() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)

        viewModel.selectFilter(.siamese)
        await waitUntil(self.service.pendingCount == 2)
        XCTAssertEqual(service.requestedBreeds, [nil, "siamese"])

        // The stale result for the old filter arrives first and must be ignored.
        service.succeed(with: milo)
        try? await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertTrue(viewModel.isLoading)

        service.succeed(with: luna)
        await waitUntil(self.viewModel.state == .loaded(self.luna))
        XCTAssertFalse(viewModel.isLoading)
    }

    func testSwitchingFiltersDoesNotChangeFavorites() async {
        viewModel.start()
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: milo)
        await waitUntil(self.viewModel.state == .loaded(self.milo))
        viewModel.favorite()

        viewModel.selectFilter(.siamese)
        await waitUntil(self.service.pendingCount == 1)
        service.succeed(with: luna)
        await waitUntil(self.viewModel.state == .loaded(self.luna))
        viewModel.selectFilter(.all)
        XCTAssertEqual(store.favorites, [milo])
    }
}
