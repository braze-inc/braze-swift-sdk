#if os(tvOS)

  import BrazeKit
  import UIKit

  extension BrazeInAppMessageUI {

    /// The view for a button on the tvOS in-app message modal.
    ///
    /// This is ``BrazeInAppMessageUI/ButtonView`` — the shared Braze button theming — plus the
    /// focus appearance tvOS requires. See ``TVFocusAppearance`` for what focus changes and how
    /// Reduce Motion affects it.
    open class TVButtonView: ButtonView {

      /// The appearance applied while the button holds focus.
      public var focusAppearance: TVFocusAppearance {
        didSet { applyFocusAppearance(using: nil) }
      }

      /// Creates and returns a button for the tvOS modal.
      /// - Parameters:
      ///   - button: A button definition as provided by BrazeKit.
      ///   - attributes: A high-level customization struct.
      ///   - focusAppearance: The appearance applied while the button holds focus.
      public init(
        button: Braze.InAppMessage.Button,
        attributes: Attributes = .tvDefaults,
        focusAppearance: TVFocusAppearance = TVFocusAppearance()
      ) {
        self.focusAppearance = focusAppearance
        super.init(button: button, attributes: attributes)
      }

      @available(*, unavailable)
      public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
      }

      // MARK: - Focus

      /// The border the button returns to when it loses focus.
      open var unfocusedBorder: TVFocusAppearance.Border {
        .init(width: attributes.borderWidth, color: theme.borderColor.uiColor)
      }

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

      // MARK: - Attributes / Theme

      open override func applyAttributes() {
        super.applyAttributes()
        // `ButtonView` resets the border to its resting width, which would drop the focus ring
        // while the button is focused.
        applyFocusAppearance(using: nil)
      }

      open override func applyTheme() {
        super.applyTheme()
        // `ButtonView` resets the border to the theme color, same as above.
        applyFocusAppearance(using: nil)
      }

    }

  }

  // MARK: - Buttons container

  extension BrazeInAppMessageUI.StackView {

    /// Creates and returns a buttons container for the tvOS modal.
    ///
    /// Buttons are laid out as follows:
    /// - One button: The intrinsic size of the button is respected.
    /// - Two or more buttons: Buttons are laid out horizontally and occupy all the available width.
    ///
    /// - Parameters:
    ///   - buttons: An array of in-app message buttons.
    ///   - attributes: The attributes applied to each button.
    ///   - focusAppearance: The appearance applied to a button while it holds focus.
    ///   - onClick: The closure executed when a button is selected.
    public convenience init?(
      tvButtons buttons: [Braze.InAppMessage.Button],
      attributes: BrazeInAppMessageUI.ButtonView.Attributes = .tvDefaults,
      focusAppearance: BrazeInAppMessageUI.TVFocusAppearance = .init(),
      onClick: @escaping (Braze.InAppMessage.Button) -> Void
    ) {
      if buttons.isEmpty { return nil }

      let subviews: [UIView] = buttons.map { data in
        let button = BrazeInAppMessageUI.TVButtonView(
          button: data,
          attributes: attributes,
          focusAppearance: focusAppearance
        )
        button.addPrimaryAction { onClick(data) }
        return button
      }

      self.init(
        arrangedSubviews: subviews.count == 1
          ? subviews.map { $0.boundedByIntrinsicContentSize(centerY: false) }
          : subviews
      )

      stack.distribution = .fillEqually
      stack.alignment = .center
      stack.axis = .horizontal
      stack.isLayoutMarginsRelativeArrangement = true
    }

  }

  // MARK: - Attributes

  extension BrazeInAppMessageUI.ButtonView.Attributes {

    /// The default button attributes for the tvOS modal.
    public static var tvDefaults: Self {
      var attributes = Self()
      attributes.padding = .init(top: 18, left: 40, bottom: 18, right: 40)
      attributes.font = .preferredFont(textStyle: .headline, weight: .semibold)
      attributes.borderWidth = 0
      attributes.cornerRadius = 12
      attributes.minWidth = 260
      attributes.maxHeight = 84
      return attributes
    }

  }

#endif
