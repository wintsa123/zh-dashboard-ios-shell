import UIKit

final class IOSCarPlayService: IOSBridgeService {
    private let presenter: () -> UIViewController?
    private weak var navigationController: UINavigationController?

    init(presenter: @escaping () -> UIViewController?) {
        self.presenter = presenter
        AppAutoStartCoordinator.shared.attach(
            onStart: { [weak self] reason in self?.present(startReason: reason) },
            onStop: { [weak self] reason in self?.close(reason: reason) }
        )
    }

    var methods: [String] { ["carplay.open"] }

    func handle(method: String, args: [Any], reply: @escaping (Any?, String?) -> Void) {
        precondition(Thread.isMainThread)
        guard method == "carplay.open", args.isEmpty,
              present(startReason: nil) else {
            reply(nil, "carplay_unavailable")
            return
        }
        reply(["ok": true], nil)
    }

    func navigationChanged() {
        close()
    }

    func applicationBackgrounded() {}

    private func present(startReason: String?) -> Bool {
        if let navigationController,
           let receiver = navigationController.viewControllers.first as? ReceiverViewController {
            if let startReason { receiver.startDashboardSession(reason: startReason) }
            return true
        }
        guard let presentingController = presenter(), presentingController.presentedViewController == nil else {
            return false
        }
        let receiver = ReceiverViewController()
        receiver.dashboardHosted = true
        let navigation = UINavigationController(rootViewController: receiver)
        navigation.modalPresentationStyle = .fullScreen
        navigationController = navigation
        presentingController.present(navigation, animated: false) {
            if let startReason { receiver.startDashboardSession(reason: startReason) }
        }
        return true
    }

    private func close(reason: String? = nil) {
        guard let navigationController else { return }
        self.navigationController = nil
        (navigationController.viewControllers.first as? ReceiverViewController)?.stopDashboardSession(reason: reason)
        navigationController.dismiss(animated: false)
    }
}
