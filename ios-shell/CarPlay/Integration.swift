import UIKit

final class IOSCarPlayService: IOSBridgeService {
    private let presenter: () -> UIViewController?
    private weak var navigationController: UINavigationController?

    init(presenter: @escaping () -> UIViewController?) {
        self.presenter = presenter
    }

    var methods: [String] { ["carplay.open"] }

    func handle(method: String, args: [Any], reply: @escaping (Any?, String?) -> Void) {
        precondition(Thread.isMainThread)
        guard method == "carplay.open", args.isEmpty,
              navigationController == nil,
              let presentingController = presenter(), presentingController.presentedViewController == nil else {
            reply(nil, "carplay_unavailable")
            return
        }

        let receiver = ReceiverViewController()
        receiver.dashboardHosted = true
        let navigation = UINavigationController(rootViewController: receiver)
        navigation.modalPresentationStyle = .fullScreen
        navigationController = navigation
        presentingController.present(navigation, animated: true) { [weak self] in
            reply(["ok": true], nil)
            self?.navigationController = navigation
        }
    }

    func navigationChanged() {
        close()
    }

    func applicationBackgrounded() {}

    private func close() {
        guard let navigationController else { return }
        self.navigationController = nil
        (navigationController.viewControllers.first as? ReceiverViewController)?.stopDashboardSession()
        navigationController.dismiss(animated: false)
    }
}
