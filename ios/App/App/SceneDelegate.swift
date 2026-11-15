import UIKit
import Capacitor

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        window = UIWindow(windowScene: windowScene)
        window?.rootViewController = MainViewController()
        window?.makeKeyAndVisible()

        SceneDelegateProxy.shared.scene(scene, willConnectTo: session, options: connectionOptions)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        SceneDelegateProxy.shared.scene(scene, openURLContexts: URLContexts)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        SceneDelegateProxy.shared.scene(scene, continue: userActivity)
    }
}

/// Keeps the launch image on screen until the remote site has finished its first
/// load, so users see the branded splash instead of a blank white page while the
/// server wakes up. Falls back to dismissing after `maxSplashSeconds` so a failed
/// or very slow load can never trap the user on the splash.
class MainViewController: CAPBridgeViewController {
    private let minSplashSeconds: TimeInterval = 1.0
    private let maxSplashSeconds: TimeInterval = 20.0

    private var splashOverlay: UIImageView?
    private var loadingObservation: NSKeyValueObservation?
    private var shownAt = Date()
    private var sawLoadingStart = false
    private var dismissed = false

    override func viewDidLoad() {
        super.viewDidLoad()

        let overlay = UIImageView(image: UIImage(named: "Splash"))
        overlay.contentMode = .scaleAspectFill
        overlay.backgroundColor = .systemBackground
        overlay.frame = view.bounds
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(overlay)
        splashOverlay = overlay
        shownAt = Date()

        // `.initial` reports the current value too, so a load that started inside
        // super.viewDidLoad() (before this observer existed) is still detected.
        loadingObservation = webView?.observe(\.isLoading, options: [.initial, .new]) { [weak self] _, change in
            guard let self = self, let isLoading = change.newValue else { return }
            DispatchQueue.main.async {
                if isLoading {
                    self.sawLoadingStart = true
                } else if self.sawLoadingStart {
                    self.dismissSplash()
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + maxSplashSeconds) { [weak self] in
            self?.dismissSplash()
        }
    }

    private func dismissSplash() {
        guard !dismissed, let overlay = splashOverlay else { return }
        dismissed = true
        let remaining = max(0, minSplashSeconds - Date().timeIntervalSince(shownAt))
        DispatchQueue.main.asyncAfter(deadline: .now() + remaining) { [weak self] in
            UIView.animate(withDuration: 0.35, animations: {
                overlay.alpha = 0
            }, completion: { _ in
                overlay.removeFromSuperview()
                self?.splashOverlay = nil
                self?.loadingObservation = nil
            })
        }
    }
}
