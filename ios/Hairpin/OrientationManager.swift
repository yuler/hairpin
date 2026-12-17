import UIKit

/// Page-level interface orientation lock: keeps the iPhone companion shell in portrait
/// and switches to full-screen landscape only while inside the unified race screen.
@MainActor
enum OrientationLock {
    private(set) static var supportedMask: UIInterfaceOrientationMask = .portrait

    static func lock(_ mask: UIInterfaceOrientationMask, preferred: UIInterfaceOrientationMask? = nil) {
        supportedMask = mask
        let targetOrientation = preferred ?? mask

        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: targetOrientation)) { _ in }
            for window in windowScene.windows {
                propagateOrientationUpdate(from: window.rootViewController)
            }
        }
    }

    private static func propagateOrientationUpdate(from controller: UIViewController?) {
        guard let controller else { return }
        controller.setNeedsUpdateOfSupportedInterfaceOrientations()
        propagateOrientationUpdate(from: controller.presentedViewController)
    }
}

/// Application delegate adaptor enforcing `OrientationLock.supportedMask`.
final class HairpinAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        MainActor.assumeIsolated {
            OrientationLock.supportedMask
        }
    }
}
