#if os(tvOS)

  import UIKit

  extension BrazeInAppMessageUI {

    /// The view holding the tvOS modal's content.
    ///
    /// This is a control so that it can take focus and report a selection. A message with no
    /// buttons is selected by selecting its body, which is what this reports; a message with
    /// buttons routes clicks through the buttons instead, and the view stops being focusable so the
    /// focus engine is not offered a focusable region wrapping other focusable controls.
    open class TVContentView: UIControl {

      /// The stack laying out the view's content.
      public let contentStack = UIStackView()

      /// Whether the view takes focus and reports a selection of the message body.
      ///
      /// Set this to `true` only when the message has no buttons.
      public var isBodySelectable: Bool = false {
        didSet {
          applyAccessibility()
          // Asking for a focus update outside a window is meaningless and UIKit logs about it.
          guard isBodySelectable != oldValue, window != nil else { return }
          setNeedsFocusUpdate()
        }
      }

      /// The text VoiceOver reads when the view holds focus.
      ///
      /// Only applies while ``isBodySelectable`` is `true`, the only time this view takes focus.
      public var voiceOverText: String? {
        didSet { applyAccessibility() }
      }

      /// The appearance applied while the view holds focus.
      public var focusAppearance: TVFocusAppearance {
        didSet { applyFocusAppearance(using: nil) }
      }

      /// Creates and returns a content view.
      /// - Parameter focusAppearance: The appearance applied while the view holds focus.
      public init(focusAppearance: TVFocusAppearance = TVFocusAppearance()) {
        self.focusAppearance = focusAppearance

        super.init(frame: .zero)

        contentStack.axis = .vertical
        contentStack.distribution = .fill
        contentStack.isLayoutMarginsRelativeArrangement = true
        addSubview(contentStack)
        contentStack.anchors.edges.pin(to: layoutMarginsGuide)

        layer.masksToBounds = true
      }

      @available(*, unavailable)
      public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
      }

      private func applyAccessibility() {
        accessibilityLabel = voiceOverText
        accessibilityTraits = .button
        isAccessibilityElement = isBodySelectable && !(voiceOverText ?? "").isEmpty
      }

      // MARK: - Focus

      open override var canBecomeFocused: Bool { isBodySelectable }

      // MARK: - Presses

      open override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard !presses.containsSelect else { return }
        super.pressesBegan(presses, with: event)
      }

      open override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard presses.containsSelect else {
          super.pressesEnded(presses, with: event)
          return
        }
        guard isBodySelectable else { return }
        sendActions(for: .primaryActionTriggered)
      }

      open override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        guard !presses.containsSelect else { return }
        super.pressesCancelled(presses, with: event)
      }

      /// The border the view returns to when it loses focus.
      open var unfocusedBorder: TVFocusAppearance.Border { .none }

      open override func didUpdateFocus(
        in context: UIFocusUpdateContext,
        with coordinator: UIFocusAnimationCoordinator
      ) {
        super.didUpdateFocus(in: context, with: coordinator)
        applyFocusAppearance(using: coordinator)
      }

      /// Applies the appearance matching the view's current focus state.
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

    }

  }

  extension Set where Element == UIPress {

    fileprivate var containsSelect: Bool { contains { $0.type == .select } }

  }

#endif
