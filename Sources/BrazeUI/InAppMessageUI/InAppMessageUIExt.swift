import BrazeKit

extension BrazeInAppMessageUI {

  private typealias Slideup = Braze.InAppMessage.Slideup
  private typealias Modal = Braze.InAppMessage.Modal
  private typealias ModalImage = Braze.InAppMessage.ModalImage
  private typealias Full = Braze.InAppMessage.Full
  private typealias FullImage = Braze.InAppMessage.FullImage
  private typealias Html = Braze.InAppMessage.Html
  private typealias Control = Braze.InAppMessage.Control

  /// The different display choices supported when receiving an in-app message from the Braze SDK.
  ///
  /// See ``BrazeInAppMessageUIDelegate/inAppMessage(_:displayChoiceForMessage:)-9w1nb``.
  public enum DisplayChoice: Sendable {

    /// The in-app message is displayed immediately.
    case now

    /// The in-app message is **not displayed** and placed on top of the ``BrazeInAppMessageUI/stack``.
    ///
    /// Use ``BrazeInAppMessageUI/presentNext()`` to display the message at the top of the stack.
    case reenqueue

    /// The in-app message is discarded.
    case discard
  }

  /// The error explaining why no view could be created for `message`.
  func noMessageViewError(for message: Braze.InAppMessage) -> Error {
    #if os(tvOS)
      switch message {
      case .slideup:
        return .unsupportedMessageType(type: "slideup")
      case .full:
        return .unsupportedMessageType(type: "full")
      case .fullImage:
        return .unsupportedMessageType(type: "fullImage")
      case .html:
        return .unsupportedMessageType(type: "html")
      case .modal, .modalImage, .control:
        return .noMessageView
      @unknown default:
        return .noMessageView
      }
    #else
      return .noMessageView
    #endif
  }

  /// Creates and return an in-app message view when `message` and `attributes` are valid,
  /// returns `nil` otherwise.
  func createMessageView(
    for message: Braze.InAppMessage,
    attributes: ViewAttributes?,
    gifViewProvider: GIFViewProvider
  ) -> InAppMessageView? {

    switch (message, attributes) {

    #if os(tvOS)
      // tvOS ships the modal and modal image templates — see `ViewAttributes.defaults(for:)`.
      // Control messages are handled below, on every platform.
      case (.modal(let modal), .tvModal(let attributes)):
        return TVModalView(
          message: modal,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )

      case (.modalImage(let modalImage), .tvModalImage(let attributes)):
        return TVModalImageView(
          message: modalImage,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )
    #else
      case (.slideup(let slideup), .slideup(let attributes)):
        return SlideupView(
          message: slideup,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )

      case (.modal(let modal), .modal(let attributes)):
        return ModalView(
          message: modal,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )

      case (.modalImage(let modalImage), .modalImage(let attributes)):
        return ModalImageView(
          message: modalImage,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )

      case (.full(let full), .full(let attributes)):
        return FullView(
          message: full,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )

      case (.fullImage(let fullImage), .fullImage(let attributes)):
        return FullImageView(
          message: fullImage,
          attributes: attributes,
          gifViewProvider: gifViewProvider
        )

      #if canImport(WebKit)
        case (.html(let html), .html(let attributes)):
          return HtmlView(message: html, attributes: attributes)
      #endif
    #endif

    case (.control(let control), _):
      return ControlView(message: control)

    default:
      return nil
    }
  }

}
