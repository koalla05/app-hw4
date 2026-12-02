import UIKit

/// Composition root: builds the dependencies from the launch environment and the first screen.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    private(set) var environment = AppEnvironment()
    private(set) var catService: CatService?
    private(set) var favoritesStore: FavoritesStore?
    private(set) var filterStore: BreedFilterStore?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        // Build dependencies before any UI is shown. Reset only when explicitly requested,
        // never merely because the app was relaunched.
        let favoritesStore = FavoritesStore()
        let filterStore = BreedFilterStore()
        if environment.shouldReset {
            favoritesStore.removeAll()
            filterStore.reset()
        }
        self.favoritesStore = favoritesStore
        self.filterStore = filterStore
        let catService = environment.makeCatService()
        self.catService = catService

        let discovery = DiscoveryViewController(
            viewModel: DiscoveryViewModel(service: catService, favoritesStore: favoritesStore, filterStore: filterStore)
        )
        let favorites = FavoritesViewController(
            viewModel: FavoritesViewModel(favoritesStore: favoritesStore)
        )

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = Self.makeTabBarController(discovery: discovery, favorites: favorites)
        window.makeKeyAndVisible()
        self.window = window
    }

    /// Two tabs; Discovery is selected first. Switching tabs never recreates a screen,
    /// so returning to Discovery does not start another request, and the tab bar stays
    /// usable while a request is pending.
    private static func makeTabBarController(
        discovery: UIViewController,
        favorites: UIViewController
    ) -> UITabBarController {
        let discoveryNav = UINavigationController(rootViewController: discovery)
        discoveryNav.tabBarItem = UITabBarItem(title: "Discover", image: UIImage(systemName: "cat"), selectedImage: UIImage(systemName: "cat.fill"))
        discoveryNav.tabBarItem.accessibilityIdentifier = "nav.discovery"

        let favoritesNav = UINavigationController(rootViewController: favorites)
        favoritesNav.tabBarItem = UITabBarItem(title: "Favorites", image: UIImage(systemName: "heart"), selectedImage: UIImage(systemName: "heart.fill"))
        favoritesNav.tabBarItem.accessibilityIdentifier = "nav.favorites"

        let tabBarController = UITabBarController()
        tabBarController.viewControllers = [discoveryNav, favoritesNav]
        tabBarController.selectedIndex = 0
        return tabBarController
    }
}
