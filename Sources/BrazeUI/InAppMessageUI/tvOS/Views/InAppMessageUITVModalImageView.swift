#if os(tvOS)

  import BrazeKit
  import UIKit

  extension BrazeInAppMessageUI {

    /// The view for modal image in-app messages on tvOS.
    ///
    /// A modal image message is its image — there is no header or body text. The image fills the
    /// content view, with the message's buttons, when it has any, laid out under it.
    ///
    /// The view can be customized using the ``attributes-swift.property`` property.
    open class TVModalImageView: UIView, InAppMessageView, TVModalTemplate {

      /// The modal image in-app message.
      public var message: Braze.InAppMessage.ModalImage {
        get { messageWrapper.wrappedValue }
        set { messageWrapper.wrappedValue = newValue }
      }

      /// Internal wrapper for the modal image in-app message.
      let messageWrapper: StructWrapper<Braze.InAppMessage.ModalImage>

      // MARK: - Attributes

      /// The attributes supported by the tvOS modal image in-app message view.
      ///
      /// Attributes can be updated in multiple ways:
      /// - Via modifying the ``defaults`` static property
      /// - Via modifying the ``BrazeInAppMessageUI/messageView`` attributes property
      /// - Via implementing the
      ///   ``BrazeInAppMessageUIDelegate/inAppMessage(_:prepareWith:)-11fog`` delegate.
      public struct Attributes: Sendable {

        /// The minimum spacing between the content view and the screen edges.
        public var margin: UIEdgeInsets = .init(top: 60, left: 60, bottom: 60, right: 60)

        /// The internal padding of the content view.
        ///
        /// The image runs to the content view's edges, so only the buttons under it are inset.
        public var padding: UIEdgeInsets = .init(top: 0, left: 64, bottom: 56, right: 64)

        /// The spacing between the image and the buttons.
        public var spacing = 40.0

        /// The spacing between the buttons.
        public var buttonsSpacing = 40.0

        /// The content view's corner radius.
        public var cornerRadius = 24.0

        /// The content view's shadow.
        public var shadow: Shadow? = Shadow.inAppMessage

        /// The content view's minimum width.
        public var minWidth: Double = 720

        /// The content view's maximum width.
        public var maxWidth: Double = 1180

        /// The content view's maximum height.
        public var maxHeight: Double = 800

        /// The image's maximum height.
        public var maxImageHeight: Double = 560

        /// The close button's diameter.
        public var closeButtonDiameter: Double = 72

        /// Whether the close button is displayed.
        ///
        /// Shares ``BrazeInAppMessageUI/TVModalView/CloseButtonVisibility`` — the two tvOS modal
        /// templates resolve it the same way.
        public var closeButtonVisibility: TVModalView.CloseButtonVisibility = .visible

        /// The buttons attributes.
        public var buttonsAttributes: BrazeInAppMessageUI.ButtonView.Attributes = .tvDefaults

        /// The appearance of a focused control.
        public var focusAppearance = TVFocusAppearance()

        /// The appearance of the content view when it is focused.
        ///
        /// The content view is only focusable when the message has no buttons — see
        /// ``BrazeInAppMessageUI/TVContentView/isBodySelectable``. It is not scaled up: an image
        /// filling most of the screen growing under focus reads as a glitch rather than as
        /// feedback.
        public var contentViewFocusAppearance: TVFocusAppearance = {
          var appearance = TVFocusAppearance()
          appearance.scale = 1
          return appearance
        }()

        /// Closure allowing further customization, executed when the view is presented.
        public var onPresent: (@MainActor @Sendable (TVModalImageView) -> Void)?

        /// Closure executed every time the view is laid out.
        public var onLayout: (@MainActor @Sendable (TVModalImageView) -> Void)?

        /// Closure executed every time the view update its theme.
        public var onTheme: (@MainActor @Sendable (TVModalImageView) -> Void)?

        /// The defaults modal image view attributes.
        ///
        /// Modifying this value updates the default appearance of all modal image in-app messages
        /// on tvOS.
        public static var defaults: Self {
          get { lock.sync { _defaults } }
          set { lock.sync { _defaults = newValue } }
        }
        nonisolated(unsafe) private static var _defaults = Self()
        private static let lock = NSRecursiveLock()

      }

      /// The view attributes (see ``Attributes-swift.struct``).
      public var attributes: Attributes {
        didSet { applyAttributes() }
      }

      /// Apply the current ``attributes-swift.property`` to the view.
      open func applyAttributes() {
        layoutMargins = attributes.margin

        // The image fills the content view, as it does on the other platforms. `TVContentView` pins its
        // content stack to its own `layoutMarginsGuide`, which carries UIKit's default 8pt inset,
        // so that is cleared here — the buttons row below supplies its own insets instead.
        contentView.layoutMargins = .zero

        let padding = attributes.padding
        contentView.contentStack.layoutMargins = .init(
          top: 0,
          left: 0,
          // Only the buttons row needs clearance beneath it. With no buttons the image runs to
          // the bottom edge rather than leaving dead space under it.
          bottom: hasButtons ? padding.bottom : 0,
          right: 0
        )
        contentView.contentStack.spacing = attributes.spacing

        buttonsContainer?.stack.layoutMargins = .init(
          top: 0,
          left: padding.left,
          bottom: 0,
          right: padding.right
        )
        buttonsContainer?.stack.spacing = attributes.buttonsSpacing

        contentView.layer.cornerRadius = attributes.cornerRadius
        shadowView.layer.cornerRadius = attributes.cornerRadius
        shadowView.shadow = attributes.shadow

        minWidthConstraint.constant = attributes.minWidth
        maxWidthConstraint.constant = attributes.maxWidth
        maxHeightConstraint.constant = attributes.maxHeight
        maxImageHeightConstraint?.constant = attributes.maxImageHeight

        closeButton.diameter = attributes.closeButtonDiameter
        closeButton.isHidden = !showsCloseButton
        closeButton.focusAppearance = attributes.focusAppearance

        contentView.focusAppearance = attributes.contentViewFocusAppearance
        voiceOverReader.focusAppearance = attributes.contentViewFocusAppearance
        buttons.forEach {
          $0.attributes = attributes.buttonsAttributes
          $0.focusAppearance = attributes.focusAppearance
        }

        // The close button may have just appeared or gone away.
        updateCloseButtonFocusGuide(focusing: nil)

        setNeedsLayout()
        layoutIfNeeded()
      }

      /// Whether the message has buttons to lay out under its image.
      var hasButtons: Bool { !message.buttons.isEmpty }

      /// The spacing between the close button and the content view's top-trailing corner.
      var closeButtonInset: Double { 24 }

      /// The gap left between ``closeButtonFocusGuide`` and the controls on either side of it.
      ///
      /// See ``BrazeInAppMessageUI/TVModalView/focusGuideInset``.
      var focusGuideInset: Double { 8 }

      /// Whether the modal draws its close button.
      ///
      /// Resolves ``Attributes-swift.struct/closeButtonVisibility``.
      open var showsCloseButton: Bool {
        switch attributes.closeButtonVisibility {
        case .visible:
          return true
        case .hidden:
          return false
        }
      }

      // MARK: - Views

      /// The provider creating the view displaying the message's image.
      public let gifViewProvider: GIFViewProvider

      /// The view displaying the message's image.
      ///
      /// Fills its bounds edge to edge, cropping any overflow, rather than letterboxing — as it
      /// does on the other platforms.
      public lazy var graphicView: UIView = {
        let imageView = gifViewProvider.view(message.imageURL)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.addAccessibilityAltText(message.imageAltText)
        return imageView
      }()

      /// The container laying out the message's buttons, when it has any.
      public lazy var buttonsContainer: StackView? = StackView(
        tvButtons: message.buttons,
        attributes: attributes.buttonsAttributes,
        focusAppearance: attributes.focusAppearance,
        onClick: { [weak self] button in self?.selectButton(button) }
      )

      /// The message's buttons.
      public var buttons: [TVButtonView] {
        buttonsContainer?.stack.arrangedSubviews.compactMap {
          ($0 as? TVButtonView)
            ?? $0.bfsSubviews.lazy.compactMap { $0 as? TVButtonView }.first { _ in true }
        } ?? []
      }

      /// The view holding the message's content.
      public lazy var contentView: TVContentView = {
        let view = TVContentView(focusAppearance: attributes.contentViewFocusAppearance)
        let content: [UIView?] = [graphicView, buttonsContainer]
        content
          .compactMap { $0 }
          .forEach { view.contentStack.addArrangedSubview($0) }
        view.isBodySelectable = message.buttons.isEmpty
        view.voiceOverText = voiceOverText
        // A message with buttons routes clicks through them. A select press that reaches this view
        // anyway, through the VoiceOver reader, must not count as a click on the message.
        view.addPrimaryAction { [weak self] in
          guard let self, self.contentView.isBodySelectable else { return }
          self.selectBody()
        }

        // Added last so it sits over the image and the buttons stay below it.
        view.addSubview(voiceOverReader)
        voiceOverReader.anchors.edges.pin(to: graphicView)
        return view
      }()

      /// What VoiceOver reads for the message: its image description.
      var voiceOverText: String? {
        TVVoiceOverReaderView.text(from: [message.imageAltText])
      }

      /// The view that lets VoiceOver focus, and so read, the image description when the message has
      /// buttons.
      ///
      /// Without buttons the content view takes focus itself and reads the description.
      lazy var voiceOverReader: TVVoiceOverReaderView = {
        let reader = TVVoiceOverReaderView(focusAppearance: attributes.contentViewFocusAppearance)
        reader.readText = message.buttons.isEmpty ? nil : voiceOverText
        reader.onVoiceOverStatusChange = { [weak self] in
          guard let self else { return }
          tvModalTemplateVoiceOverStatusDidChange(
            focusedItem: UIFocusSystem.focusSystem(for: self)?.focusedItem
          )
        }
        return reader
      }()

      /// The modal's close button.
      public lazy var closeButton = TVCloseButtonView(
        diameter: attributes.closeButtonDiameter,
        focusAppearance: attributes.focusAppearance
      )

      /// The view drawing the content view's shadow.
      public lazy var shadowView = ShadowView(.inAppMessage)

      // MARK: - Lifecycle

      /// Creates and returns a tvOS modal image in-app message view.
      /// - Parameters:
      ///   - message: The modal image in-app message.
      ///   - attributes: The high-level customization struct.
      ///   - gifViewProvider: The provider creating the view displaying the message's image.
      ///   - presented: Whether the view is already visible to the user.
      public init(
        message: Braze.InAppMessage.ModalImage,
        attributes: Attributes = .defaults,
        gifViewProvider: GIFViewProvider = .shared,
        presented: Bool = false
      ) {
        self.messageWrapper = .init(wrappedValue: message)
        self.attributes = attributes
        self.gifViewProvider = gifViewProvider
        self.presented = presented

        super.init(frame: .zero)

        addSubview(shadowView)
        addSubview(contentView)
        addSubview(closeButton)
        addLayoutGuide(closeButtonFocusGuide)
        installInternalConstraints()
        updateCloseButtonFocusGuide(focusing: nil)

        addGestureRecognizer(menuPressGesture)
        closeButton.addPrimaryAction { [weak self] in self?.dismiss() }

        applyTheme()
        applyAttributes()
        applyAccessibilityLanguage(message.language)

        alpha = presented ? 1 : 0
      }

      @available(*, unavailable)
      public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
      }

      // MARK: - Theme

      /// The current theme.
      public var theme: Braze.InAppMessage.Theme { message.theme(for: traitCollection) }

      /// Apply the current ``theme`` to the view.
      open func applyTheme() {
        contentView.backgroundColor = theme.backgroundColor.uiColor
        closeButton.applyTheme(theme)
        buttons.forEach { $0.applyTheme() }
        shadowView.alpha = theme.backgroundColor.a
        backgroundColor = theme.frameColor.uiColor

        attributes.onTheme?(self)
        setNeedsDisplay()
      }

      open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyTheme()
      }

      // MARK: - Layout

      open var presentationConstraintsInstalled = false
      var minWidthConstraint: NSLayoutConstraint!
      var maxWidthConstraint: NSLayoutConstraint!
      var maxHeightConstraint: NSLayoutConstraint!
      var maxImageHeightConstraint: NSLayoutConstraint?

      open override func layoutSubviews() {
        super.layoutSubviews()
        installPresentationConstraintsIfNeeded()
        attributes.onLayout?(self)
      }

      /// Installs the view's internal constraints.
      open func installInternalConstraints() {
        // Dummy frame for the first layout pass.
        frame = CGRect(origin: .zero, size: TVScreen.size)
        Constraints {
          // Image
          maxImageHeightConstraint = graphicView.anchors.height.lessThanOrEqual(
            attributes.maxImageHeight
          )
          if let imageSize = imageSize(url: message.imageURL) {
            let aspectRatio = imageSize.width / imageSize.height
            let aspectConstraint = graphicView.anchors.width.equal(
              graphicView.anchors.height.multiplied(by: aspectRatio)
            )
            aspectConstraint.priority = .defaultHigh + 1
          }

          // Close button
          closeButton.anchors.top.equal(contentView.anchors.top, constant: closeButtonInset)
          closeButton.anchors.trailing.equal(
            contentView.anchors.trailing,
            constant: -closeButtonInset
          )

          // Content view
          minWidthConstraint = contentView.anchors.width.greaterThanOrEqual(attributes.minWidth)
          minWidthConstraint.priority = .defaultHigh
          maxWidthConstraint = contentView.anchors.width.lessThanOrEqual(attributes.maxWidth)
          maxHeightConstraint = contentView.anchors.height.lessThanOrEqual(attributes.maxHeight)

          contentView.anchors.top.greaterThanOrEqual(layoutMarginsGuide.anchors.top)
          contentView.anchors.leading.greaterThanOrEqual(layoutMarginsGuide.anchors.leading)
          contentView.anchors.trailing.lessThanOrEqual(layoutMarginsGuide.anchors.trailing)
          contentView.anchors.bottom.lessThanOrEqual(layoutMarginsGuide.anchors.bottom)
          contentView.anchors.centerX.align()
          contentView.anchors.centerY.align()

          // Close button focus guide
          closeButtonFocusGuide.anchors.leading.equal(contentView.anchors.leading)
          closeButtonFocusGuide.anchors.trailing.equal(contentView.anchors.trailing)
          if let buttonsContainer {
            closeButtonFocusGuide.anchors.top.equal(
              closeButton.anchors.bottom,
              constant: focusGuideInset
            )
            closeButtonFocusGuide.anchors.bottom.equal(
              buttonsContainer.anchors.top,
              constant: -focusGuideInset
            )
          } else {
            closeButtonFocusGuide.anchors.bottom.equal(
              contentView.anchors.top,
              constant: -focusGuideInset
            )
            closeButtonFocusGuide.anchors.height.equal(focusGuideInset)
          }

          // Shadow
          shadowView.anchors.edges.pin(to: contentView)
        }
      }

      open func installPresentationConstraintsIfNeeded() {
        tvModalTemplateInstallPresentationConstraintsIfNeeded()
      }

      // MARK: - Focus

      /// The element that receives focus when the modal finishes presenting.
      ///
      /// This is the last of the message's buttons, or the close button when the message has no
      /// buttons, or the image itself when it has neither.
      open var defaultFocusEnvironment: UIFocusEnvironment {
        tvModalTemplateDefaultFocusEnvironment
      }

      open override var preferredFocusEnvironments: [UIFocusEnvironment] {
        [defaultFocusEnvironment]
      }

      /// Bridges the gap between the message's buttons and the close button.
      public let closeButtonFocusGuide = UIFocusGuide()

      /// Points ``closeButtonFocusGuide`` at whichever control focus should reach next.
      ///
      /// - Parameter focusedItem: The item that is gaining focus.
      open func updateCloseButtonFocusGuide(focusing focusedItem: UIFocusItem?) {
        tvModalTemplateUpdateCloseButtonFocusGuide(focusing: focusedItem)
      }

      open override func didUpdateFocus(
        in context: UIFocusUpdateContext,
        with coordinator: UIFocusAnimationCoordinator
      ) {
        super.didUpdateFocus(in: context, with: coordinator)
        updateCloseButtonFocusGuide(focusing: context.nextFocusedItem)
      }

      /// Whether focus is allowed to move to the given item.
      ///
      /// - Parameter nextFocusedItem: The item focus is moving to, or `nil` when focus is leaving
      ///                              for nothing.
      /// - Returns: `true` when the item belongs to the modal.
      open func allowsFocusMove(to nextFocusedItem: UIFocusItem?) -> Bool {
        tvModalTemplateAllowsFocusMove(to: nextFocusedItem)
      }

      open override func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool {
        super.shouldUpdateFocus(in: context) && allowsFocusMove(to: context.nextFocusedItem)
      }

      /// Moves focus to ``defaultFocusEnvironment``.
      ///
      /// See ``BrazeInAppMessageUI/TVModalView/moveFocusToDefaultElement()`` for why this goes
      /// through the focus system rather than `setNeedsFocusUpdate()`.
      open func moveFocusToDefaultElement() {
        tvModalTemplateMoveFocusToDefaultElement()
      }

      // MARK: - Presentation

      /// Whether the view is visible to the user.
      public var presented: Bool = false {
        didSet { alpha = presented ? 1 : 0 }
      }

      /// Presents the message view to the user.
      /// - Parameter completion: The block executed once the view is fully visible to the user.
      public func present(completion: (() -> Void)? = nil) {
        tvModalTemplatePresent(animated: message.animateIn, completion: completion)
      }

      /// Dismisses the message view.
      /// - Parameter completion: The block executed once the view is fully hidden from the user.
      @objc
      public func dismiss(completion: (() -> Void)? = nil) {
        tvModalTemplateDismiss(animated: message.animateOut, completion: completion)
      }

      func invokeOnPresent() {
        attributes.onPresent?(self)
      }

      // MARK: - Selection

      /// Logs the selection of one of the message's buttons, dismisses the modal, then processes
      /// the button's click action.
      /// - Parameter button: The selected button.
      open func selectButton(_ button: Braze.InAppMessage.Button) {
        tvModalTemplateSelectButton(button)
      }

      /// Logs the selection of the image, dismisses the modal, then processes the message's click
      /// action.
      ///
      /// Only reachable when the message has no buttons — see
      /// ``BrazeInAppMessageUI/TVContentView/isBodySelectable``.
      open func selectBody() {
        tvModalTemplateSelectBody(clickAction: message.clickAction)
      }

      // MARK: - User Interactions

      /// The gesture recognizing a press of the remote's Menu button.
      open lazy var menuPressGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(menuPress))
        gesture.allowedPressTypes = [NSNumber(value: UIPress.PressType.menu.rawValue)]
        return gesture
      }()

      @objc
      func menuPress(_ gesture: UITapGestureRecognizer) {
        tvModalTemplateHandleMenuPress(gesture)
      }

    }

  }

#endif
