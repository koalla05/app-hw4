import UIKit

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
        catService = environment.makeCatService()

        // Placeholder UI until the discovery/favorites screens are implemented (step 2–3).
        let window = UIWindow(windowScene: windowScene)
        let controller = UIViewController()
        controller.view.backgroundColor = .systemBackground
        controller.view.accessibilityIdentifier = "hw4Starter"
        let label = UILabel()
        label.text = "HW4 Starter"
        label.font = .preferredFont(forTextStyle: .title1)
        label.textAlignment = .center
        label.accessibilityIdentifier = "HW4 Starter"
        controller.view.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: controller.view.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: controller.view.centerYAnchor)
        ])
        window.rootViewController = UINavigationController(rootViewController: controller)
        window.makeKeyAndVisible()
        self.window = window
    }
}
