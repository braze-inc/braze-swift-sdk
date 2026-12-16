import BrazeKit
import UIKit

extension BrazeInAppMessageUI {

  /// The window displaying Braze's in-app messages.
  ///
  /// The window capture and process touch events from:
  /// - The ``InAppMessageView`` or one of its subviews
  /// - Any view while a view controller is presented over the message
  /// - Any view while a visible, non-empty html in-app message is displayed
  ///
  /// All other touch events are passed down to the next window by UIKit.
  open class Window: UIWindow, BrazeInAppMessageWindowType {

    open override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
      guard let view = super.hitTest(point, with: event) else {
        return nil
      }

      let isWindowTouch =
        view is InAppMessageView
        || view.responders.lazy.contains { $0 is InAppMessageView }
        || messageViewController?.presentedViewController != nil
        || displaysVisibleHtmlMessage

      return isWindowTouch ? view : nil
    }

    /// The message view controller being displayed.
    var messageViewController: ViewController? {
      rootViewController as? ViewController
    }

    var displaysVisibleHtmlMessage: Bool {
      guard let messageViewController, messageViewController.message.html != nil else {
        return false
      }
      let messageView = messageViewController.messageView
      return messageView.window === self && !messageView.isHidden && !messageView.bounds.isEmpty
    }

  }

}
