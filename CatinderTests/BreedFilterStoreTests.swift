import XCTest
@testable import Catinder

@MainActor
final class BreedFilterStoreTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL { directory.appending(path: "breedFilter.txt") }

    override func setUp() {
        super.setUp()
        directory = FileManager.default.temporaryDirectory.appending(path: "BreedFilterStoreTests-\(UUID().uuidString)")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    func testDefaultsToAll() {
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).filter, .all)
    }

    func testSavePersistsAcrossInstances() {
        let store = BreedFilterStore(fileURL: fileURL)
        store.save(.siamese)
        XCTAssertEqual(store.filter, .siamese)
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).filter, .siamese)
    }

    func testResetRestoresAllAndPersists() {
        let store = BreedFilterStore(fileURL: fileURL)
        store.save(.tabby)
        store.reset()
        XCTAssertEqual(store.filter, .all)
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).filter, .all)
    }

    func testUnknownContentFallsBackToAll() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("persian".utf8).write(to: fileURL)
        XCTAssertEqual(BreedFilterStore(fileURL: fileURL).filter, .all)
    }

    func testFilterValuesMatchSpecification() {
        XCTAssertEqual(BreedFilter.allCases.map(\.rawValue), ["all", "tabby", "siamese"])
        XCTAssertEqual(BreedFilter.allCases.map(\.breedID), [nil, "tabby", "siamese"])
    }

    func testFixtureFilteredSequences() async throws {
        let service = FixtureCatService()
        var tabby: [String] = []
        for _ in 0..<3 { tabby.append(try await service.nextCat(breedID: BreedFilter.tabby.breedID).id) }
        let siamese = try await service.nextCat(breedID: BreedFilter.siamese.breedID).id
        let all = try await service.nextCat(breedID: BreedFilter.all.breedID).id
        XCTAssertEqual(tabby, ["milo", "leo", "milo"])
        XCTAssertEqual(siamese, "luna")
        XCTAssertEqual(all, "milo", "Each filter has its own sequence")
    }
}
