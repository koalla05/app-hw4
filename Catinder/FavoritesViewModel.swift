import Foundation

/// Drives the favorites screen: exposes saved cats in insertion order (earliest first)
/// and removes them. UI-independent so it can be unit-tested.
final class FavoritesViewModel: NSObject {
    /// What one favorites row displays.
    struct Row: Equatable {
        let id: String
        let title: String
        let subtitle: String
        let imageName: String
    }

    /// Called whenever the list of favorites changes (from any screen).
    var onChange: (() -> Void)?

    private let favoritesStore: FavoritesStore

    init(favoritesStore: FavoritesStore) {
        self.favoritesStore = favoritesStore
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(storeDidChange),
            name: FavoritesStore.didChangeNotification, object: favoritesStore
        )
    }

    var rows: [Row] {
        favoritesStore.favorites.map {
            Row(id: $0.id, title: $0.id.capitalized, subtitle: $0.breedName, imageName: $0.imageName)
        }
    }

    var isEmpty: Bool { favoritesStore.favorites.isEmpty }

    func remove(id: String) {
        favoritesStore.remove(id: id)
    }

    @objc private func storeDidChange() {
        onChange?()
    }
}
