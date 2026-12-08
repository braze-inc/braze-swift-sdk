#if os(tvOS)

  import BrazeKit
  import UIKit

  extension BrazeInAppMessageUI {

    /// The dismiss control on the tvOS in-app message modal.
    ///
    /// This is the modal's own close button, distinct from the message's buttons. It reads as
    /// "Close" to VoiceOver regardless of the glyph it draws.
    open class TVCloseButtonView: UIButton {

      /// The appearance applied while the button holds focus.
      public var focusAppearance: TVFocusAppearance {
        didSet { applyFocusAppearance(using: nil) }
      }

      /// The diameter of the button.
      public var diameter: Double {
        didSet { diameterConstraint.constant = diameter }
      }

      /// Creates and returns a close button.
      /// - Parameters:
      ///   - diameter: The diameter of the button.
      ///   - focusAppearance: The appearance applied while the button holds focus.
      public init(
        diameter: Double = 72,
        focusAppearance: TVFocusAppearance = TVFocusAppearance()
      ) {
        self.diameter = diameter
        self.focusAppearance = focusAppearance

        super.init(frame: .zero)

        setTitle("✕", for: .normal)
        titleLabel?.font = .systemFont(ofSize: 32, weight: .medium)
        accessibilityLabel = localize(
          "braze.in-app-message.close-button.title",
          for: .inAppMessage
        )

        diameterConstraint = anchors.width.equal(diameter)
        anchors.height.equal(anchors.width)

        layer.masksToBounds = true
      }

      @available(*, unavailable)
      public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
      }

      // MARK: - Layout

      var diameterConstraint: NSLayoutConstraint!

      open override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
      }

      // MARK: - Focus

      /// The border the button returns to when it loses focus.
      open var unfocusedBorder: TVFocusAppearance.Border { .none }

      open override func didUpdateFocus(
        in context: UIFocusUpdateContext,
        with coordinator: UIFocusAnimationCoordinator
      ) {
        super.didUpdateFocus(in: context, with: coordinator)
        applyFocusAppearance(using: coordinator)
      }

      /// Applies the appearance matching the button's current focus state.
      /// - Parameter coordinator: The focus animation coordinator. Pass `nil` to apply the change
      ///                          immediately.
      open func applyFocusAppearance(using coordinator: UIFocusAnimationCoordinator?) {
        focusAppearance.apply(
          to: self,
          focused: isFocused,
          unfocusedBorder: unfocusedBorder,
          using: coordinator
        )
      }

      // MARK: - Theme

      /// Applies the message theme to the button.
      /// - Parameter theme: The current message theme.
      open func applyTheme(_ theme: Braze.InAppMessage.Theme) {
        setTitleColor(theme.closeButtonColor.uiColor, for: .normal)
        backgroundColor = theme.backgroundColor.uiColor
      }

    }

  }

#endif
