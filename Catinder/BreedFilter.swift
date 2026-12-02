import Foundation

/// Bonus: the breed filter on discovery. `rawValue` is the value exposed by
/// `breed.selection`; `breedID` is what is passed to `CatService.nextCat(breedID:)`.
nonisolated enum BreedFilter: String, CaseIterable, Codable {
    case all
    case tabby
    case siamese

    var breedID: String? {
        switch self {
        case .all: nil
        case .tabby: "tabby"
        case .siamese: "siamese"
        }
    }

    var title: String {
        switch self {
        case .all: "All"
        case .tabby: "Tabby"
        case .siamese: "Siamese"
        }
    }
}

/// Persists the active breed filter as a small file in Application Support, written
/// atomically on every change (same approach as `FavoritesStore`). Defaults to `.all`.
///
/// `nonisolated` for the same reason as `FavoritesStore`: deallocating a default-MainActor
/// plain Swift class crashed when built with Xcode 26.3.
nonisolated final class BreedFilterStore {
    private let fileURL: URL

    private(set) var filter: BreedFilter

    init(fileURL: URL = BreedFilterStore.defaultFileURL) {
        self.fileURL = fileURL
        filter = (try? Data(contentsOf: fileURL))
            .flatMap { String(data: $0, encoding: .utf8) }
            .flatMap(BreedFilter.init(rawValue:)) ?? .all
    }

    static var defaultFileURL: URL {
        URL.applicationSupportDirectory.appending(path: "breedFilter.txt")
    }

    func save(_ filter: BreedFilter) {
        self.filter = filter
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Data(filter.rawValue.utf8).write(to: fileURL, options: .atomic)
        } catch {
            assertionFailure("Failed to save breed filter: \(error)")
        }
    }

    /// Restores `.all` (used for `CATINDER_RESET=1`).
    func reset() {
        filter = .all
        try? FileManager.default.removeItem(at: fileURL)
    }
}
