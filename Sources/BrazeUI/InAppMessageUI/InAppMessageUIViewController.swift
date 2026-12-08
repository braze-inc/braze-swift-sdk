import BrazeKit
import UIKit

extension BrazeInAppMessageUI {

  /// The view controller presenting the in-app message view in the ``Window``.
  ///
  /// This view controller is responsible for:
  /// - orientation handling
  /// - keyboard avoidance (via its view being a ``ContainerView``)
  /// - status bar hide behavior
  /// - preferences proxying
  open class ViewController: UIViewController {

    /// The message displayed by `messageView`.
    var message: Braze.InAppMessage

    /// The message view diplayed.
    var messageView: InAppMessageView

    /// The message view container view.
    var containerView: ContainerView

    /// The message view presented state.
    var presented: Bool = false

    /// The in-app message ui instance.
    ///
    /// Used by the in-app message view for delegate handling.
    weak var ui: BrazeInAppMessageUI?

    #if os(tvOS)

      /// The click action to process once the message is dismissed.
      ///
      /// tvOS presents the message from the app's own view controller, so anything the click action
      /// presents while the message is still up would be presented from the message and removed
      /// with it.
      var deferredClickAction: ((ViewController) -> Void)?

    #else

      /// The preferences proxy.
      ///
      /// See ``BrazeInAppMessageUI/PresentationContext/preferencesProxy``.
      weak var preferencesProxy: UIViewController?

      /// The preferred orientation.
      ///
      /// The view controller will adopt the preferred orientation until the **device** orientation
      /// changes. At that point, the view controller will adopt any orientation matching
      /// `supportedOrientations`.
      var preferredOrientation: UIInterfaceOrientation

      /// The orientations supported by the message.
      var supportedOrientations: UIInterfaceOrientationMask

      /// The status bar hide behavior.
      ///
      /// See ``BrazeInAppMessageUI/PresentationContext/statusBarHideBehavior`.`
      var statusBarHideBehavior: StatusBarHideBehavior

      /// The message view preferred status bar hidden state.
      ///
      /// The message view can set this value via ``InAppMessageView/prefersStatusBarHidden`` to
      /// customize the status bar hidden state.
      var messageViewPrefersStatusBarHidden: Bool? {
        didSet {
          #if !os(visionOS)
            setNeedsStatusBarAppearanceUpdate()
          #endif
        }
      }

    #endif

    /// The message view initial accessibility element.
    ///
    /// If assigned, VoiceOver will focus on this element when the message view is presented.
    var messageViewInitialAccessibilityElement: Any?

    /// Flag indicating whether the message is being dismissed or has already been dismissed.
    var messageDismissed: Bool = false

    // MARK: - Initialization

    #if os(tvOS)

      /// Creates an in-app message view controller.
      /// - Parameters:
      ///   - ui: The in-app message ui instance.
      ///   - context: The in-app message presentaiton context.
      ///   - messageView: The in-app message view.
      init(
        ui: BrazeInAppMessageUI,
        context: PresentationContext,
        messageView: InAppMessageView
      ) {
        self.ui = ui
        message = context.message
        self.messageView = messageView
        containerView = .init()

        super.init(nibName: nil, bundle: nil)
      }

    #else

      /// Creates an in-app message view controller.
      /// - Parameters:
      ///   - ui: The in-app message ui instance.
      ///   - context: The in-app message presentaiton context.
      ///   - messageView: The in-app message view.
      ///   - keyboard: The keybord frame notifier.
      init(
        ui: BrazeInAppMessageUI,
        context: PresentationContext,
        messageView: InAppMessageView,
        keyboard: KeyboardFrameNotifier? = nil
      ) {
        let keyboard = keyboard ?? .shared
        let traits = context.preferencesProxy?.traitCollection

        self.ui = ui
        message = context.message
        self.messageView = messageView
        preferencesProxy = context.preferencesProxy
        preferredOrientation = context.preferredOrientation
        supportedOrientations = context.message.orientation.mask(for: traits)
        statusBarHideBehavior = context.statusBarHideBehavior
        containerView = .init(keyboard: keyboard)

        super.init(nibName: nil, bundle: nil)
      }

    #endif

    required public init?(coder: NSCoder) {
      fatalError("init(coder:) has not been implemented")
    }

    // MARK: - LifeCycle

    open override func loadView() {
      self.view = containerView
    }

    open override func viewDidLoad() {
      super.viewDidLoad()
      platformViewDidLoad()
    }

    open override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      if presented { return }

      platformViewWillAddMessageView()
      messageView.present {
        // If the message was dismissed while being presented, dismiss it again to ensure that
        // cleanup occured properly.
        if self.messageDismissed {
          self.dismissMessage()
        }
      }
      presented = true
    }

    open func dismissMessage(completion: (() -> Void)? = nil) {
      messageDismissed = true
      messageView.dismiss(completion: completion)
    }

  }

}

// MARK: - Platform-specific lifecycle and overrides

#if os(tvOS)

  extension BrazeInAppMessageUI.ViewController {

    func platformViewDidLoad() {
      // Add the message view before the window becomes key for focus engine to correctly
      // allow focus on the view
      view.addSubview(messageView)
    }

    func platformViewWillAddMessageView() {
      // tvOS adds the message view in `viewDidLoad` — see above.
    }

    // MARK: - Focus

    /// Directs the focus engine into the message view, which in turn focuses its own default
    /// element and traps focus for as long as it is presented.
    open override var preferredFocusEnvironments: [UIFocusEnvironment] {
      [messageView]
    }

    // MARK: - Dismissal

    open override func viewDidDisappear(_ animated: Bool) {
      super.viewDidDisappear(animated)
      guard ui?.presentedViewController === self else { return }
      guard isBeingDismissed, !messageDismissed else { return }
      dismissMessage()
    }

    /// Runs the click action deferred until the message was dismissed, if there is one.
    func runDeferredClickAction() {
      let clickAction = deferredClickAction
      deferredClickAction = nil
      clickAction?(self)
    }

    /// Tears down this controller's host presentation, clearing the presenter's
    /// `presentedViewController` once UIKit has finished dismissing it.
    func dismissPresentedController(completion: @escaping () -> Void) {
      // Marks the dismissal as already handled so `viewDidDisappear` above does not treat the
      // dismiss transition this triggers as an unrelated, UIKit-initiated one.
      messageDismissed = true

      func finish() {
        ui?.presentedViewController = nil
        completion()
      }

      guard let presenter = presentingViewController else {
        finish()
        return
      }

      if presented {
        presenter.dismiss(animated: false, completion: finish)
      } else {
        DispatchQueue.main.async {
          presenter.dismiss(animated: false, completion: finish)
        }
      }
    }

  }

#else

  extension BrazeInAppMessageUI.ViewController {

    func platformViewDidLoad() {
      #if !os(visionOS)
        NotificationCenter.default.addObserver(
          self,
          selector: #selector(notifyOrientationChange),
          name: UIDevice.orientationDidChangeNotification, object: nil
        )
      #endif
    }

    func platformViewWillAddMessageView() {
      view.addSubview(messageView)
    }

    // MARK: - Orientation

    open override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
      !presented
        ? preferredOrientationMask
        : supportedOrientations
    }

    var preferredOrientationMask: UIInterfaceOrientationMask {
      let supported = supportedOrientations
      switch preferredOrientation {
      case .unknown:
        return .all
      case .portrait where supported.contains(.portrait):
        return .portrait
      case .portraitUpsideDown where supported.contains(.portraitUpsideDown):
        return .portraitUpsideDown
      case .landscapeLeft where supported.contains(.landscapeLeft):
        return .landscapeLeft
      case .landscapeRight where supported.contains(.landscapeRight):
        return .landscapeRight
      default:
        return .all
      }
    }

    @objc
    func notifyOrientationChange() {
      #if !os(visionOS)
        setNeedsStatusBarAppearanceUpdate()
      #endif
      if #available(iOS 16.0, *) {
        UIView.performWithoutAnimation {
          setNeedsUpdateOfSupportedInterfaceOrientations()
        }
      }
    }

    open override func viewWillTransition(
      to size: CGSize,
      with coordinator: UIViewControllerTransitionCoordinator
    ) {
      super.viewWillTransition(to: size, with: coordinator)

      // Hide shadow view during modal / full rotation animation
      let modalShadowView =
        (self.messageView as? BrazeInAppMessageUI.ModalView)?.shadowView
        ?? (self.messageView as? BrazeInAppMessageUI.ModalImageView)?.shadowView
      // Apply attributes during animation so that modals / fulls can adapt to the size changes
      let modalApplyAttributes =
        (self.messageView as? BrazeInAppMessageUI.ModalView)?.applyAttributes
        ?? (self.messageView as? BrazeInAppMessageUI.ModalImageView)?.applyAttributes

      coordinator.animate(
        alongsideTransition: { context in
          modalShadowView?.isHidden = true
          modalApplyAttributes?()
        },
        completion: { context in
          modalShadowView?.isHidden = false
        }
      )
    }

    // MARK: - Preferences

    open override var prefersStatusBarHidden: Bool {
      switch statusBarHideBehavior {
      case .auto:
        #if os(visionOS)
          return messageViewPrefersStatusBarHidden ?? false
        #else
          return messageViewPrefersStatusBarHidden
            ?? preferencesProxy?.prefersStatusBarHidden
            ?? false
        #endif
      case .hidden:
        return true
      case .visible:
        return false
      }
    }

    open override var childForStatusBarStyle: UIViewController? {
      preferencesProxy
    }

    open override var preferredStatusBarStyle: UIStatusBarStyle {
      #if os(visionOS)
        return .default
      #else
        return preferencesProxy?.preferredStatusBarStyle ?? .default
      #endif
    }

    open override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
      #if os(visionOS)
        return .fade
      #else
        return preferencesProxy?.preferredStatusBarUpdateAnimation ?? .fade
      #endif
    }

    open override var prefersHomeIndicatorAutoHidden: Bool {
      preferencesProxy?.prefersHomeIndicatorAutoHidden ?? false
    }

    open override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
      preferencesProxy?.preferredScreenEdgesDeferringSystemGestures ?? []
    }

    open override var prefersPointerLocked: Bool {
      preferencesProxy?.prefersPointerLocked ?? false
    }

    #if os(visionOS)
      open override var preferredContainerBackgroundStyle: UIContainerBackgroundStyle {
        .hidden
      }
    #endif

  }

#endif
