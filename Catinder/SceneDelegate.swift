import UIKit

/// Composition root: builds the dependencies from the launch environment and the first screen.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    private(set) var environment = AppEnvironment()
    private(set) var catService: CatService?
    private(set) var favoritesStore: FavoritesStore?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        // Build dependencies before any UI is shown. Reset only when explicitly requested,
        // never merely because the app was relaunched.
        let favoritesStore = FavoritesStore()
        if environment.shouldReset {
            favoritesStore.removeAll()
        }
        self.favoritesStore = favoritesStore
        let catService = environment.makeCatService()
        self.catService = catService

        let discoveryViewModel = DiscoveryViewModel(service: catService, favoritesStore: favoritesStore)
        let discovery = DiscoveryViewController(viewModel: discoveryViewModel)

        // Discovery is the only screen for now; the tab bar with Favorites comes in step 3.
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UINavigationController(rootViewController: discovery)
        window.makeKeyAndVisible()
        self.window = window
    }
}
