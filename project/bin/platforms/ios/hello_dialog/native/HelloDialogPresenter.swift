import UIKit

@objcMembers
public class HelloDialogPresenter: NSObject {
    public static func presentHelloDialog(
        title: String,
        message: String,
        bridgePtr: UnsafeMutableRawPointer?,
        onDismiss: @escaping (UnsafeMutableRawPointer?, String) -> Void
    ) {
        DispatchQueue.main.async {
            guard let presenterVC = topViewController() else {
                onDismiss(bridgePtr, "no_presenter")
                return
            }

            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Say Hi", style: .default) { _ in
                onDismiss(bridgePtr, "say_hi")
            })
            alert.addAction(UIAlertAction(title: "Close", style: .cancel) { _ in
                onDismiss(bridgePtr, "close")
            })

            presenterVC.present(alert, animated: true)
        }
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let activeWindow = scenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? scenes.flatMap(\.windows).first

        var top = activeWindow?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}