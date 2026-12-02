import Foundation

/// Persists favorite cats (IDs plus displayed data) as JSON in Application Support.
/// Order is insertion order, earliest first. Every mutation is written to disk immediately
/// (atomic write), so favorites survive app termination.
///
/// `nonisolated` opts this plain model class out of the target's default `MainActor`
/// isolation. With Xcode 26.3, deallocating the MainActor-isolated version crashed with
/// "pointer being freed was not allocated" (seen on CI in unit tests that release a store);
/// Xcode 26.6 did not reproduce it. The store is still only used from the main thread.
nonisolated final class FavoritesStore {
    static let didChangeNotification = Notification.Name("FavoritesStore.didChange")

    private let fileURL: URL
    private(set) var favorites: [Cat]

    init(fileURL: URL = FavoritesStore.defaultFileURL) {
        self.fileURL = fileURL
        favorites = Self.load(from: fileURL)
    }

    static var defaultFileURL: URL {
        URL.applicationSupportDirectory.appending(path: "favorites.json")
    }

    func contains(id: String) -> Bool {
        favorites.contains { $0.id == id }
    }

    /// Appends the cat unless a cat with the same ID is already saved (idempotent).
    func add(_ cat: Cat) {
        guard !contains(id: cat.id) else { return }
        favorites.append(cat)
        persist()
    }

    func remove(id: String) {
        guard contains(id: id) else { return }
        favorites.removeAll { $0.id == id }
        persist()
    }

    func removeAll() {
        favorites = []
        try? FileManager.default.removeItem(at: fileURL)
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(favorites)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            assertionFailure("Failed to save favorites: \(error)")
        }
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }

    private static func load(from url: URL) -> [Cat] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Cat].self, from: data)) ?? []
    }
}
