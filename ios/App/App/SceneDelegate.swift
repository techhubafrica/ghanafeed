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
/// server wakes up. If the site cannot be reached (offline, DNS failure, server
/// down) or is still empty after `maxSplashSeconds`, a "Try again" screen is shown
/// instead of leaving the user on a blank page.
class MainViewController: CAPBridgeViewController {
    private let minSplashSeconds: TimeInterval = 1.0
    private let maxSplashSeconds: TimeInterval = 20.0

    private var splashOverlay: UIImageView?
    private var retryView: UIView?
    private var loadingObservation: NSKeyValueObservation?
    private var shownAt = Date()
    private var sawLoadingStart = false
    private var dismissed = false
    private var attempt = 0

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
                } else if self.sawLoadingStart && !self.dismissed {
                    self.sawLoadingStart = false
                    self.verifyContent(attempt: self.attempt)
                }
            }
        }

        scheduleTimeout()
    }

    // MARK: - Load outcome

    private func scheduleTimeout() {
        let current = attempt
        DispatchQueue.main.asyncAfter(deadline: .now() + maxSplashSeconds) { [weak self] in
            guard let self = self, self.attempt == current, !self.dismissed else { return }
            self.verifyContent(attempt: current)
        }
    }

    /// A failed first load leaves an empty about:blank page, so check that the page has content.
    private func verifyContent(attempt current: Int) {
        guard attempt == current, !dismissed else { return }
        webView?.evaluateJavaScript("document.body ? document.body.childElementCount : 0") { [weak self] result, _ in
            DispatchQueue.main.async {
                guard let self = self, self.attempt == current, !self.dismissed else { return }
                let count = (result as? Int) ?? 0
                if count > 0 {
                    self.dismissSplash()
                } else {
                    self.showRetry()
                }
            }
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

    // MARK: - Retry screen

    private func showRetry() {
        guard retryView == nil else { return }

        let container = UIView(frame: view.bounds)
        container.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.backgroundColor = .systemBackground

        let icon = UIImageView(image: UIImage(systemName: "wifi.slash"))
        icon.tintColor = .secondaryLabel
        icon.contentMode = .scaleAspectFit
        icon.heightAnchor.constraint(equalToConstant: 56).isActive = true

        let title = UILabel()
        title.text = "Can't connect"
        title.font = .preferredFont(forTextStyle: .title2)
        title.textAlignment = .center

        let message = UILabel()
        message.text = "Check your internet connection and try again."
        message.font = .preferredFont(forTextStyle: .body)
        message.textColor = .secondaryLabel
        message.textAlignment = .center
        message.numberOfLines = 0

        var config = UIButton.Configuration.filled()
        config.title = "Try again"
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 28, bottom: 12, trailing: 28)
        let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
            self?.retry()
        })

        let stack = UIStackView(arrangedSubviews: [icon, title, message, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 14
        stack.setCustomSpacing(24, after: message)
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -32)
        ])

        container.alpha = 0
        view.addSubview(container)
        retryView = container
        UIView.animate(withDuration: 0.25) { container.alpha = 1 }
    }

    private func retry() {
        attempt += 1
        sawLoadingStart = false
        shownAt = Date()
        retryView?.removeFromSuperview()
        retryView = nil
        if let url = bridge?.config.appStartServerURL {
            webView?.load(URLRequest(url: url))
        } else {
            webView?.reload()
        }
        scheduleTimeout()
    }
}
