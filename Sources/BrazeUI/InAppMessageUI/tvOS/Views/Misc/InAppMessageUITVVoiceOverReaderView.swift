#if os(tvOS)

  import UIKit

  extension BrazeInAppMessageUI {

    /// A transparent view that takes focus while VoiceOver is running so that it reads the message's
    /// content aloud.
    ///
    /// This view sits over the text of a message that has buttons as a sibling rather than a container,
    /// so focus can still move from it to the buttons below.
    ///
    /// It never takes focus when VoiceOver is off and it does nothing when selected.
    final class TVVoiceOverReaderView: UIView {

      /// The text VoiceOver reads when the view is focused.
      var readText: String? {
        didSet {
          accessibilityLabel = readText
          isAccessibilityElement = hasReadText
        }
      }

      /// The appearance applied while the view holds focus.
      var focusAppearance: TVFocusAppearance

      /// Reports whether VoiceOver is running.
      var isVoiceOverRunning: () -> Bool = { UIAccessibility.isVoiceOverRunning }

      /// Called when VoiceOver starts or stops.
      var onVoiceOverStatusChange: (() -> Void)?

      private var hasReadText: Bool { !(readText ?? "").isEmpty }

      init(focusAppearance: TVFocusAppearance = TVFocusAppearance()) {
        self.focusAppearance = focusAppearance
        super.init(frame: .zero)
        backgroundColor = .clear
        accessibilityTraits = .staticText
        NotificationCenter.default.addObserver(
          self,
          selector: #selector(voiceOverStatusDidChange),
          name: UIAccessibility.voiceOverStatusDidChangeNotification,
          object: nil
        )
      }

      @available(*, unavailable)
      required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
      }

      /// Joins the non-empty parts into the text VoiceOver reads, each on its own line so that
      /// VoiceOver pauses between them.
      static func text(from parts: [String?]) -> String? {
        let text = parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
        return text.isEmpty ? nil : text
      }

      // MARK: - Focus

      override var canBecomeFocused: Bool { isVoiceOverRunning() && hasReadText }

      @objc
      func voiceOverStatusDidChange() {
        onVoiceOverStatusChange?()
      }

      override func didUpdateFocus(
        in context: UIFocusUpdateContext,
        with coordinator: UIFocusAnimationCoordinator
      ) {
        super.didUpdateFocus(in: context, with: coordinator)
        focusAppearance.apply(
          to: self,
          focused: isFocused,
          unfocusedBorder: .none,
          using: coordinator
        )
      }

    }

  }

#endif
