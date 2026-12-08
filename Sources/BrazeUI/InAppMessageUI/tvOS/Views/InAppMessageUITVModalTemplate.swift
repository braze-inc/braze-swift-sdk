#if os(tvOS)

  import BrazeKit
  import UIKit

  extension BrazeInAppMessageUI {

    /// The size of an Apple TV screen in points.
    enum TVScreen {
      static let size = CGSize(width: 1920, height: 1080)
    }

    /// Shared focus routing, presentation, and dismissal behavior for tvOS modal templates.

    @MainActor
    protocol TVModalTemplate: InAppMessageView {

      /// The view holding the message's content.
      var contentView: TVContentView { get }

      /// The view that lets VoiceOver focus, and so read, the text of a message with buttons.
      var voiceOverReader: TVVoiceOverReaderView { get }

      /// The modal's close button.
      var closeButton: TVCloseButtonView { get }

      /// Bridges the gap between the message's buttons and the close button.
      var closeButtonFocusGuide: UIFocusGuide { get }

      /// The message's buttons.
      var buttons: [TVButtonView] { get }

      /// Whether the modal draws its close button.
      var showsCloseButton: Bool { get }

      /// Whether the view has already installed its edge-pinning presentation constraints.
      var presentationConstraintsInstalled: Bool { get set }

      /// Whether the view is visible to the user.
      var presented: Bool { get set }

      /// The element that receives focus when the modal finishes presenting.
      var defaultFocusEnvironment: UIFocusEnvironment { get }

      /// Installs the view's edge-pinning presentation constraints, once a superview exists.
      func installPresentationConstraintsIfNeeded()

      /// Moves focus to ``defaultFocusEnvironment``.
      func moveFocusToDefaultElement()

      /// Points ``closeButtonFocusGuide`` at whichever control focus should reach next.
      func updateCloseButtonFocusGuide(focusing focusedItem: UIFocusItem?)

      /// Calls the view's `onPresent` customization closure with itself.
      ///
      /// Each template's closure is typed to its own class (e.g. `(TVModalView) -> Void`), so it
      /// cannot be expressed generically here.
      func invokeOnPresent()
    }

  }

  extension BrazeInAppMessageUI.TVModalTemplate where Self: UIView {

    // MARK: - Focus

    /// The element that receives focus when the modal finishes presenting.
    ///
    /// This is the VoiceOver reader while VoiceOver is running, so the message is read before its
    /// buttons. Otherwise it is the last of the message's buttons, or the close button when the
    /// message has no buttons, or the content view itself when it has neither.
    var tvModalTemplateDefaultFocusEnvironment: UIFocusEnvironment {
      if voiceOverReader.canBecomeFocused {
        return voiceOverReader
      }
      if let primaryButton = buttons.last {
        return primaryButton
      }
      if showsCloseButton {
        return closeButton
      }
      return contentView
    }

    /// Points ``closeButtonFocusGuide`` at whichever control focus should reach next.
    /// - Parameter focusedItem: The item that is gaining focus.
    func tvModalTemplateUpdateCloseButtonFocusGuide(focusing focusedItem: UIFocusItem?) {
      guard showsCloseButton else {
        closeButtonFocusGuide.preferredFocusEnvironments = []
        return
      }

      if focusedItem === closeButton {
        let destination: UIFocusEnvironment? =
          voiceOverReader.canBecomeFocused
          ? voiceOverReader
          : buttons.last ?? (contentView.isBodySelectable ? contentView : nil)
        closeButtonFocusGuide.preferredFocusEnvironments = destination.map { [$0] } ?? []
      } else {
        closeButtonFocusGuide.preferredFocusEnvironments = [closeButton]
      }
    }

    /// Whether focus is allowed to move to the given item.
    /// - Parameter nextFocusedItem: The item focus is moving to, or `nil` when focus is leaving
    ///                              for nothing.
    /// - Returns: `true` when the item belongs to the modal.
    func tvModalTemplateAllowsFocusMove(to nextFocusedItem: UIFocusItem?) -> Bool {
      var environment: UIFocusEnvironment? = nextFocusedItem
      while let current = environment {
        if current === self { return true }
        environment = current.parentFocusEnvironment
      }
      return false
    }

    /// Moves focus to ``defaultFocusEnvironment``.
    ///
    /// Goes through the focus system rather than `setNeedsFocusUpdate()` because focus may
    /// currently sit outside the modal.
    func tvModalTemplateMoveFocusToDefaultElement() {
      guard window != nil else { return }

      if let focusSystem = UIFocusSystem.focusSystem(for: self) {
        focusSystem.requestFocusUpdate(to: defaultFocusEnvironment)
        focusSystem.updateFocusIfNeeded()
      } else {
        setNeedsFocusUpdate()
        updateFocusIfNeeded()
      }
    }

    /// Moves focus onto the VoiceOver reader when VoiceOver starts, and off it when VoiceOver stops.
    /// - Parameter focusedItem: The item that holds focus.
    func tvModalTemplateVoiceOverStatusDidChange(focusedItem: UIFocusItem?) {
      updateCloseButtonFocusGuide(focusing: focusedItem)
      if voiceOverReader.canBecomeFocused || focusedItem === voiceOverReader {
        moveFocusToDefaultElement()
      }
    }

    // MARK: - Layout

    /// Installs the view's edge-pinning presentation constraints, once a superview exists.
    func tvModalTemplateInstallPresentationConstraintsIfNeeded() {
      guard let superview, !presentationConstraintsInstalled else { return }
      presentationConstraintsInstalled = true
      anchors.edges.pin()
      setNeedsLayout()
      superview.layoutIfNeeded()
    }

    // MARK: - Presentation

    /// Presents the message view to the user.
    /// - Parameters:
    ///   - animated: Whether the presentation is animated.
    ///   - completion: The block executed once the view is fully visible to the user.
    func tvModalTemplatePresent(animated: Bool, completion: (() -> Void)?) {
      installPresentationConstraintsIfNeeded()

      willPresent()
      invokeOnPresent()

      // Send VoiceOver to whatever the focus engine is about to focus, so the two agree.
      initialAccessibilityElement = defaultFocusEnvironment

      UIView.performWithoutAnimation {
        superview?.layoutIfNeeded()
      }

      // Take focus before the animation as well as after it. The window became key while this
      // view was still outside the hierarchy, so focus may be sitting on the app behind the
      // modal, where a remote press would reach the app instead of the message.
      moveFocusToDefaultElement()

      UIView.animate(
        withDuration: animated ? 0.25 : 0,
        animations: { self.presented = true },
        completion: { _ in
          self.moveFocusToDefaultElement()
          self.logImpression()
          completion?()
          self.didPresent()
        }
      )
    }

    /// Dismisses the message view.
    /// - Parameters:
    ///   - animated: Whether the dismissal is animated.
    ///   - completion: The block executed once the view is fully hidden from the user.
    func tvModalTemplateDismiss(animated: Bool, completion: (() -> Void)?) {
      isUserInteractionEnabled = false
      willDismiss()
      UIView.animate(
        withDuration: animated ? 0.25 : 0,
        animations: { self.presented = false },
        completion: { _ in
          completion?()
          self.didDismiss()
        }
      )
    }

    // MARK: - Selection

    /// Logs the selection of one of the message's buttons, dismisses the modal, then processes the
    /// button's click action.
    /// - Parameter button: The selected button.
    func tvModalTemplateSelectButton(_ button: Braze.InAppMessage.Button) {
      logClick(buttonId: "\(button.id)")
      dismissThenProcess(clickAction: button.clickAction, buttonId: "\(button.id)")
    }

    /// Logs the selection of the message body, dismisses the modal, then processes the given click
    /// action.
    ///
    /// Only reachable when the message has no buttons — see `TVContentView.isBodySelectable`.
    /// - Parameter clickAction: The message's click action.
    func tvModalTemplateSelectBody(clickAction: Braze.InAppMessage.ClickAction) {
      logClick()
      dismissThenProcess(clickAction: clickAction, buttonId: nil)
    }

    /// Dismisses the modal and processes the click action once the app's own view controller is
    /// back on top, so anything the click action presents is not presented from the modal.
    private func dismissThenProcess(
      clickAction: Braze.InAppMessage.ClickAction,
      buttonId: String?
    ) {
      controller?.deferredClickAction = { [weak self] controller in
        self?.process(
          clickAction: clickAction,
          buttonId: buttonId,
          target: nil,
          controller: controller
        )
      }
      dismiss(completion: nil)
    }

    // MARK: - User Interactions

    /// Handles a press of the remote's Menu button by dismissing the modal.
    func tvModalTemplateHandleMenuPress(_ gesture: UITapGestureRecognizer) {
      guard gesture.state == .ended else { return }
      dismiss(completion: nil)
    }
  }

#endif
