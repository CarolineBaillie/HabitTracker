import UIKit
import FirebaseAuth

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Configure a single navigation stack as the app's root so all screens push full-screen
        guard let windowScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: windowScene)
        // If signed out, begin at Login; otherwise go to home
        // Note: ViewController will check for valid user profile and redirect if needed
        let initialVC: UIViewController
        if Auth.auth().currentUser == nil {
            initialVC = LoginViewController()
        } else {
            initialVC = ViewController()
        }
        let navigationController = UINavigationController(rootViewController: initialVC)
        navigationController.navigationBar.prefersLargeTitles = false
        window.rootViewController = navigationController
        self.window = window
        window.makeKeyAndVisible()
    }
}

