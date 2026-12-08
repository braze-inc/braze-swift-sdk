#if os(tvOS)

  import UIKit

  extension UIControl {

    /// Adds a closure executed when the control's primary action is triggered.
    func addPrimaryAction(_ action: @escaping () -> Void) {
      @objc final class Receiver: NSObject {
        let action: () -> Void
        init(_ action: @escaping () -> Void) { self.action = action }
        @objc func receive() { action() }
      }
      let receiver = Receiver(action)
      addTarget(receiver, action: #selector(Receiver.receive), for: .primaryActionTriggered)
      objc_setAssociatedObject(self, UUID().uuidString, receiver, .OBJC_ASSOCIATION_RETAIN)
    }

  }

#endif
