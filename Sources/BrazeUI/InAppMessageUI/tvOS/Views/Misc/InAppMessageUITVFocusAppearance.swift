#if os(tvOS)

  import UIKit

  extension BrazeInAppMessageUI {

    /// The appearance a control takes while it holds tvOS focus.
    ///
    /// A control describes both sides of the focus transition with the same ``Border`` type: this
    /// struct carries the focused side, and the control passes its own unfocused border to
    /// ``apply(to:focused:unfocused:using:)``.
    ///
    /// The scale is a motion effect and is suppressed when the Reduce Motion accessibility setting
    /// is enabled. The border is not, so a focused control stays visibly distinct either way.
    public struct TVFocusAppearance: Sendable {

      /// The border drawn around a control in one of its focus states.
      public struct Border: Sendable {

        /// A border that draws nothing.
        public static let none = Border(width: 0, color: .clear)

        /// The width of the border.
        public var width: Double

        /// The color of the border.
        public var color: UIColor

        /// Creates and returns a border.
        /// - Parameters:
        ///   - width: The width of the border.
        ///   - color: The color of the border.
        public init(width: Double, color: UIColor) {
          self.width = width
          self.color = color
        }
      }

      /// The scale applied to the focused control (default: `1.06`).
      ///
      /// Suppressed when Reduce Motion is enabled.
      public var scale: Double = 1.06

      /// The border drawn around the focused control (default: `4pt.` white).
      ///
      /// This is the focus indicator that stays visible when Reduce Motion suppresses the scale.
      public var border: Border = .init(width: 4, color: .white)

      /// The duration of the focus transition (default: `0.2s`).
      public var duration: TimeInterval = 0.2

      /// Creates and returns a focus appearance.
      public init() {}

    }

  }

  extension BrazeInAppMessageUI.TVFocusAppearance {

    /// Whether the scale effect is currently suppressed by the Reduce Motion accessibility setting.
    @MainActor
    public var suppressesScale: Bool { UIAccessibility.isReduceMotionEnabled }

    /// The transform a control takes for the given focus state.
    ///
    /// Returns the identity transform while Reduce Motion is enabled.
    /// - Parameter focused: Whether the control holds focus.
    /// - Returns: The transform to apply.
    @MainActor
    public func transform(focused: Bool) -> CGAffineTransform {
      guard focused, !suppressesScale else { return .identity }
      return CGAffineTransform(scaleX: scale, y: scale)
    }

    /// Applies the focused or unfocused appearance to a view.
    ///
    /// The change is animated alongside the focus update unless Reduce Motion is enabled, in which
    /// case it is applied immediately.
    ///
    /// - Parameters:
    ///   - view: The view to update.
    ///   - focused: Whether the view holds focus.
    ///   - unfocusedBorder: The border the view returns to when it loses focus.
    ///   - coordinator: The focus animation coordinator. Pass `nil` to apply the change
    ///                  immediately.
    @MainActor
    public func apply(
      to view: UIView,
      focused: Bool,
      unfocusedBorder: Border,
      using coordinator: UIFocusAnimationCoordinator?
    ) {
      let border = focused ? self.border : unfocusedBorder
      let changes = {
        view.transform = self.transform(focused: focused)
        view.layer.borderWidth = border.width
        view.layer.borderColor = border.color.cgColor
      }

      guard let coordinator, !suppressesScale else {
        changes()
        return
      }

      coordinator.addCoordinatedAnimations(
        { UIView.animate(withDuration: self.duration, animations: changes) },
        completion: nil
      )
    }

  }

#endif
