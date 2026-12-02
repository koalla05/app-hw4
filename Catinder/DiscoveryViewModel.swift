import Foundation

/// Drives the discovery screen. Owns the single in-flight request and the screen state.
/// UI-independent so it can be unit-tested with a stub `CatService`.
final class DiscoveryViewModel: NSObject {
    enum State: Equatable {
        case idle
        case loading
        case loaded(Cat)
        case failed
    }

    private(set) var state: State = .idle {
        didSet { onStateChange?(state) }
    }

    /// Called on the main actor after every state change.
    var onStateChange: ((State) -> Void)?

    /// Called when favorites change (e.g. removed on the favorites screen), so the
    /// favorite button can reflect whether the displayed cat is saved.
    var onFavoritesChange: (() -> Void)?

    private let service: CatService
    private let favoritesStore: FavoritesStore
    private let filterStore: BreedFilterStore
    private var currentTask: Task<Void, Never>?

    init(service: CatService, favoritesStore: FavoritesStore, filterStore: BreedFilterStore) {
        self.service = service
        self.favoritesStore = favoritesStore
        self.filterStore = filterStore
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(favoritesDidChange),
            name: FavoritesStore.didChangeNotification, object: favoritesStore
        )
    }

    @objc private func favoritesDidChange() {
        onFavoritesChange?()
    }

    var displayedCat: Cat? {
        if case .loaded(let cat) = state { return cat }
        return nil
    }

    var isLoading: Bool { currentTask != nil }

    /// Bonus: the active (persisted) breed filter; requests, next and retry use it.
    var filter: BreedFilter { filterStore.filter }

    var isDisplayedCatFavorite: Bool {
        displayedCat.map { favoritesStore.contains(id: $0.id) } ?? false
    }

    /// Requests the first cat. Called once when the screen appears for the first time.
    func start() {
        guard state == .idle else { return }
        requestNextCat()
    }

    func next() { requestNextCat() }

    func retry() { requestNextCat() }

    /// Bonus: selects a breed filter, persists it, and requests the next cat for that filter
    /// from the same service. A request that is still pending for the previous filter is
    /// cancelled first, so there is never more than one request in flight and its stale
    /// result is ignored.
    func selectFilter(_ filter: BreedFilter) {
        filterStore.save(filter)
        currentTask?.cancel()
        currentTask = nil
        requestNextCat()
    }

    /// Saves the displayed cat. Idempotent; does nothing while loading or after a failure.
    func favorite() {
        guard let cat = displayedCat else { return }
        favoritesStore.add(cat)
    }

    /// Starts a request unless one is already in flight (only one request at a time).
    private func requestNextCat() {
        guard currentTask == nil else { return }
        state = .loading
        let breedID = filter.breedID
        currentTask = Task { [weak self, service] in
            let result: Result<Cat, Error>
            do {
                result = .success(try await service.nextCat(breedID: breedID))
            } catch {
                result = .failure(error)
            }
            guard let self, !Task.isCancelled else { return }
            self.currentTask = nil
            switch result {
            case .success(let cat): self.state = .loaded(cat)
            case .failure: self.state = .failed
            }
        }
    }
}
