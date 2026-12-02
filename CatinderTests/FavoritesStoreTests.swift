import XCTest
@testable import Catinder

@MainActor
final class FavoritesStoreTests: XCTestCase {
    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory
            .appending(path: "FavoritesStoreTests-\(UUID().uuidString)")
            .appending(path: "favorites.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        super.tearDown()
    }

    private let milo = FixtureCatService.cats[0]
    private let luna = FixtureCatService.cats[1]
    private let leo = FixtureCatService.cats[2]

    func testStartsEmptyWhenNoFile() {
        XCTAssertEqual(FavoritesStore(fileURL: fileURL).favorites, [])
    }

    func testAddIsIdempotentAndKeepsInsertionOrder() {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(luna)
        store.add(milo)
        store.add(luna)
        XCTAssertEqual(store.favorites.map(\.id), ["luna", "milo"])
    }

    func testRemoveThenAddAppendsAtEnd() {
        let store = FavoritesStore(fileURL: fileURL)
        [milo, luna, leo].forEach(store.add)
        store.remove(id: "milo")
        store.add(milo)
        XCTAssertEqual(store.favorites.map(\.id), ["luna", "leo", "milo"])
    }

    func testPersistsAcrossInstances() {
        let store = FavoritesStore(fileURL: fileURL)
        [milo, luna, leo].forEach(store.add)
        store.remove(id: "luna")

        let reloaded = FavoritesStore(fileURL: fileURL)
        XCTAssertEqual(reloaded.favorites, [milo, leo])
    }

    func testRemoveAllClearsPersistedData() {
        let store = FavoritesStore(fileURL: fileURL)
        store.add(milo)
        store.removeAll()
        XCTAssertEqual(store.favorites, [])
        XCTAssertEqual(FavoritesStore(fileURL: fileURL).favorites, [])
    }

    func testCorruptFileLoadsAsEmpty() throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: fileURL)
        XCTAssertEqual(FavoritesStore(fileURL: fileURL).favorites, [])
    }
}

@MainActor
final class AppEnvironmentTests: XCTestCase {
    func testParsesScenarioAndReset() {
        let env = AppEnvironment(environment: ["CATINDER_SCENARIO": "fail-first", "CATINDER_RESET": "1"])
        XCTAssertEqual(env.scenario, .failFirst)
        XCTAssertTrue(env.shouldReset)
    }

    func testDefaultsWithoutVariables() {
        let env = AppEnvironment(environment: [:])
        XCTAssertNil(env.scenario)
        XCTAssertFalse(env.shouldReset)
    }

    func testResetRequiresExactlyOne() {
        XCTAssertFalse(AppEnvironment(environment: ["CATINDER_RESET": "0"]).shouldReset)
    }

    func testFailFirstServiceFailsOnceThenReturnsMilo() async throws {
        let service = AppEnvironment(environment: ["CATINDER_SCENARIO": "fail-first"]).makeCatService()
        do {
            _ = try await service.nextCat(breedID: nil)
            XCTFail("Expected first request to fail")
        } catch {}
        let cat = try await service.nextCat(breedID: nil)
        XCTAssertEqual(cat.id, "milo")
    }

    func testSuccessServiceStartsAtMilo() async throws {
        let cat = try await AppEnvironment(environment: ["CATINDER_SCENARIO": "success"])
            .makeCatService().nextCat(breedID: nil)
        XCTAssertEqual(cat.id, "milo")
    }
}
