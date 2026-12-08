#if os(tvOS)

  import BrazeKit
  import UIKit

  extension BrazeInAppMessageUI {

    /// The view for modal in-app messages on tvOS.
    ///
    /// The view can be customized using the ``attributes-swift.property`` property.
    open class TVModalView: UIView, InAppMessageView, TVModalTemplate {

      /// The modal in-app message.
      public var message: Braze.InAppMessage.Modal {
        get { messageWrapper.wrappedValue }
        set { messageWrapper.wrappedValue = newValue }
      }

      /// Internal wrapper for the modal in-app message.
      let messageWrapper: StructWrapper<Braze.InAppMessage.Modal>

      // MARK: - Attributes

      /// Whether the modal draws its close button.
      public enum CloseButtonVisibility: Sendable {

        /// Always draw the close button.
        ///
        /// This is the default: the close button is drawn whether the message waits for the
        /// user to dismiss it or dismisses itself after a delay.
        case visible

        /// Never draw the close button.
        ///
        /// The remote's Menu button still dismisses the modal.
        case hidden
      }

      /// The attributes supported by the tvOS modal in-app message view.
      ///
      /// Attributes can be updated by modifying the ``defaults`` static property, or by modifying
      /// the ``attributes-swift.property`` property of an individual view.
      public struct Attributes: Sendable {

        /// The minimum spacing between the content view and the screen's safe area.
        public var margin: UIEdgeInsets = .init(top: 60, left: 60, bottom: 60, right: 60)

        /// The internal padding of the content view.
        public var padding: UIEdgeInsets = .init(top: 56, left: 64, bottom: 56, right: 64)

        /// The spacing between the header and message.
        public var labelsSpacing = 16.0

        /// The spacing between the graphic, the text and the buttons.
        public var spacing = 40.0

        /// The spacing between buttons.
        public var buttonsSpacing = 40.0

        /// The font for the header.
        public var headerFont: UIFont = .preferredFont(textStyle: .title2, weight: .bold)

        /// The font for the message.
        public var messageFont: UIFont = .preferredFont(forTextStyle: .body)

        /// The content view's corner radius.
        public var cornerRadius = 24.0

        /// The content view's shadow.
        public var shadow: Shadow? = Shadow.inAppMessage

        /// The width of the content view.
        public var width: Double = 1080

        /// The maximum height of the content view.
        public var maxHeight: Double = 800

        /// The maximum height of the message's image.
        public var maxImageHeight: Double = 280

        /// The height of the message's icon.
        public var iconHeight: Double = 120

        /// The diameter of the close button.
        public var closeButtonDiameter: Double = 72

        /// Whether the modal draws its close button.
        public var closeButtonVisibility: CloseButtonVisibility = .visible

        /// The buttons attributes.
        public var buttonsAttributes: BrazeInAppMessageUI.ButtonView.Attributes = .tvDefaults

        /// The appearance applied to a button or the close button while it holds focus.
        public var focusAppearance = TVFocusAppearance()

        /// The appearance applied to the content view while it holds focus.
        ///
        /// The content view only takes focus when the message has no buttons. It does not scale — scaling
        /// the content view scales everything drawn inside it — so it shows focus with its border alone.
        public var contentViewFocusAppearance: TVFocusAppearance = {
          var appearance = TVFocusAppearance()
          appearance.scale = 1
          return appearance
        }()

        /// Closure allowing further customization, executed when the view is about to be presented.
        public var onPresent: (@MainActor @Sendable (TVModalView) -> Void)?

        /// Closure executed every time the view is laid out.
        public var onLayout: (@MainActor @Sendable (TVModalView) -> Void)?

        /// Closure executed every time the view updates its theme.
        public var onTheme: (@MainActor @Sendable (TVModalView) -> Void)?

        /// The default tvOS modal view attributes.
        ///
        /// Modify this value directly to apply the customizations to all tvOS modal in-app messages
        /// presented by the SDK.
        public static var defaults: Self {
          get { lock.sync { _defaults } }
          set { lock.sync { _defaults = newValue } }
        }
        nonisolated(unsafe) private static var _defaults = Self()

        /// The lock guarding the static properties.
        private static let lock = NSRecursiveLock()
      }

      /// The high-level customization struct.
      public var attributes: Attributes {
        didSet { applyAttributes() }
      }

      /// Apply the current ``attributes-swift.property`` to the view.
      open func applyAttributes() {
        layoutMargins = attributes.margin

        let padding = attributes.padding
        contentView.contentStack.layoutMargins = .init(
          top: contentTopMargin,
          left: 0,
          bottom: padding.bottom,
          right: 0
        )
        contentView.contentStack.spacing = attributes.spacing

        textView.layoutMargins = .init(top: 0, left: padding.left, bottom: 0, right: padding.right)
        buttonsContainer?.stack.layoutMargins = .init(
          top: 0,
          left: padding.left,
          bottom: 0,
          right: padding.right
        )
        buttonsContainer?.stack.spacing = attributes.buttonsSpacing

        textView.attributes = .init(
          modal: message, attributes: attributes, traitCollection: traitCollection)

        contentView.layer.cornerRadius = attributes.cornerRadius
        shadowView.layer.cornerRadius = attributes.cornerRadius
        shadowView.shadow = attributes.shadow

        widthConstraint.constant = attributes.width
        maxHeightConstraint.constant = attributes.maxHeight
        iconHeightConstraint?.constant = attributes.iconHeight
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

      /// Whether the message carries an image.
      var hasImage: Bool {
        if case .image = message.graphic { return true }
        return false
      }

      /// Whether the message has a header or a message to show.
      var hasText: Bool {
        !message.header.isEmpty || !message.message.isEmpty
      }

      /// The spacing above the content view's content.
      ///
      /// An image runs to the top edge of the content view, so it gets no spacing at all. Otherwise the
      /// content has to clear the close button, which is drawn over the content view's top-trailing corner
      /// — without this a long header runs underneath it.
      var contentTopMargin: Double {
        if hasImage { return 0 }
        guard showsCloseButton else { return attributes.padding.top }
        let closeButtonClearance =
          closeButtonInset + attributes.closeButtonDiameter + closeButtonInset
        return max(attributes.padding.top, closeButtonClearance)
      }

      /// The spacing between the close button and the content view's top-trailing corner.
      var closeButtonInset: Double { 24 }

      /// The gap left between ``closeButtonFocusGuide`` and the controls on either side of it.
      ///
      /// The focus engine ignores a guide that touches the item focus is moving from, and a focused
      /// control is drawn scaled up — see ``TVFocusAppearance/scale`` — so it grows a couple of
      /// points past its own frame and into a guide pinned flush against it. Without this gap the
      /// guide is silently skipped and focus does not move at all.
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

      /// The message's image, before it is centered in the full-width wrapper ``graphicView``
      /// returns for it.
      var imageView: UIView?

      /// The view displaying the message's image or icon, when it has one.
      public lazy var graphicView: UIView? = {
        switch message.graphic {

        case .icon(let symbol):
          let iconView = IconView(symbol: symbol, theme: theme)
            .boundedByIntrinsicContentSize()
          iconView.addAccessibilityAltText(message.imageAltText)
          return iconView

        case .image(let url):
          let imageView = gifViewProvider.view(url)
          imageView.contentMode = .scaleAspectFit
          self.imageView = imageView
          let wrapper = imageView.boundedByIntrinsicContentSize()
          wrapper.addAccessibilityAltText(message.imageAltText)
          return wrapper

        default:
          return nil
        }
      }()

      /// The view displaying the message's header and message.
      ///
      /// The header is truncated to one line, and content longer than the content view can show is
      /// truncated with an ellipsis.
      public lazy var textView: ModalTextView = {
        let textView = ModalTextView(
          header: message.header,
          message: message.message,
          attributes: .init(
            modal: message,
            attributes: attributes,
            traitCollection: traitCollection
          ),
          language: message.language
        )
        textView.truncatesOverflowingText = true
        textView.headerLineLimit = 1
        return textView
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
        let content: [UIView?] = [graphicView, hasText ? textView : nil, buttonsContainer]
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

        // Added last so it sits over the text and the buttons stay below it.
        view.addSubview(voiceOverReader)
        let readerAnchor: UIView = hasText ? textView : (graphicView ?? view)
        voiceOverReader.anchors.edges.pin(to: readerAnchor)
        return view
      }()

      /// What VoiceOver reads for the message: its image description, header and message.
      var voiceOverText: String? {
        TVVoiceOverReaderView.text(from: [message.imageAltText, message.header, message.message])
      }

      /// The view that lets VoiceOver focus, and so read, the message when it has buttons.
      ///
      /// Without buttons the content view takes focus itself and reads the message.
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

      /// Creates and returns a tvOS modal in-app message view.
      /// - Parameters:
      ///   - message: The modal in-app message.
      ///   - attributes: The high-level customization struct.
      ///   - gifViewProvider: The provider creating the view displaying the message's image.
      ///   - presented: Whether the view is already visible to the user.
      public init(
        message: Braze.InAppMessage.Modal,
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
        textView.attributes = .init(
          modal: message,
          attributes: attributes,
          traitCollection: traitCollection
        )
        contentView.backgroundColor = theme.backgroundColor.uiColor
        closeButton.applyTheme(theme)
        shadowView.alpha = theme.backgroundColor.a
        backgroundColor = theme.frameColor.uiColor

        attributes.onTheme?(self)
      }

      open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyAttributes()
        applyTheme()
      }

      // MARK: - Layout

      open var presentationConstraintsInstalled = false
      var widthConstraint: NSLayoutConstraint!
      var maxHeightConstraint: NSLayoutConstraint!
      var iconHeightConstraint: NSLayoutConstraint?
      var maxImageHeightConstraint: NSLayoutConstraint?

      open override func layoutSubviews() {
        super.layoutSubviews()
        installPresentationConstraintsIfNeeded()
        attributes.onLayout?(self)
      }

      open func installInternalConstraints() {
        // Dummy frame for the first layout pass.
        frame = CGRect(origin: .zero, size: TVScreen.size)
        Constraints {

          // Graphic
          switch (message.graphic, graphicView) {
          case (.image(let url), .some(let wrapper)):
            maxImageHeightConstraint = wrapper.anchors.height.lessThanOrEqual(
              attributes.maxImageHeight
            )
            if let imageView, let imageSize = imageSize(url: url) {
              let aspectRatio = imageSize.width / imageSize.height
              imageView.anchors.width.equal(imageView.anchors.height.multiplied(by: aspectRatio))
            }
          case (.icon, .some(let iconView)):
            iconHeightConstraint = iconView.anchors.height.equal(attributes.iconHeight)
          default:
            break
          }

          closeButton.anchors.top.equal(contentView.anchors.top, constant: closeButtonInset)
          closeButton.anchors.trailing.equal(
            contentView.anchors.trailing,
            constant: -closeButtonInset
          )

          // Content view
          widthConstraint = contentView.anchors.width.equal(attributes.width)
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
            // It spans the content view between the close button and the buttons row, so that moving up
            // from a button — or down from the close button — lands in it. It stops short of the
            // buttons so it never competes with them for focus arriving from elsewhere.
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
      /// buttons, or the message body when it has neither.
      ///
      /// The last button is the message's primary action. The message body is a tvOS-only fallback.
      open var defaultFocusEnvironment: UIFocusEnvironment {
        tvModalTemplateDefaultFocusEnvironment
      }

      open override var preferredFocusEnvironments: [UIFocusEnvironment] {
        [defaultFocusEnvironment]
      }

      /// Bridges the gap between the message's buttons and the close button.
      ///
      /// Its destination follows the current focus — see ``updateCloseButtonFocusGuide(focusing:)``.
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
      /// Does nothing when the view is not in a window: there is no focus system to talk to, and
      /// UIKit logs about being asked anyway.
      ///
      /// This goes through the focus system rather than ``UIFocusEnvironment/setNeedsFocusUpdate()``
      /// because focus may currently sit **outside** the modal, and `setNeedsFocusUpdate()` is a
      /// no-op unless the environment it is called on already contains the focused item. That is
      /// the common case here: the message window becomes key while this view is still outside the
      /// view hierarchy — the view controller only adds it in `viewDidAppear` — so the focus
      /// engine's first update cannot reach the modal and leaves focus on the app behind it.
      /// `requestFocusUpdate(to:)` moves focus regardless of where it currently is.
      ///
      /// VoiceOver is pointed at the same element separately, via
      /// ``InAppMessageView/initialAccessibilityElement``.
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

      /// Logs the selection of the message body, dismisses the modal, then processes the message's
      /// click action.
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

  // MARK: - Text view attributes

  extension BrazeInAppMessageUI.ModalTextView.Attributes {

    /// Creates and returns modal text view attributes from a tvOS modal in-app message.
    /// - Parameters:
    ///   - modal: The modal in-app message.
    ///   - attributes: The tvOS modal view attributes.
    ///   - traitCollection: The current trait collection.
    public init(
      modal: Braze.InAppMessage.Modal,
      attributes: BrazeInAppMessageUI.TVModalView.Attributes,
      traitCollection: UITraitCollection
    ) {
      let theme = modal.theme(for: traitCollection)
      self.init(
        header: .init(
          color: theme.headerTextColor.uiColor,
          font: attributes.headerFont,
          alignment: modal.headerTextAlignment.nsTextAlignment(forTraits: traitCollection)
        ),
        message: .init(
          color: theme.textColor.uiColor,
          font: attributes.messageFont,
          alignment: modal.messageTextAlignment.nsTextAlignment(forTraits: traitCollection)
        ),
        headerMessageSpacing: attributes.labelsSpacing
      )
    }

  }

#endif
