import BrazeKit
import UIKit

extension BrazeInAppMessageUI {

  // A view displaying modal and full in-app messages' header and message according the Braze's
  // specs.
  public final class ModalTextView: UIScrollView {

    /// The view's header string.
    public var header: String {
      didSet { invalidateDisplayedHeader() }
    }

    /// The view's message string.
    public var message: String {
      didSet { updateTextViewContent() }
    }

    /// The view's attributes for customization.
    public var attributes: Attributes {
      didSet {
        // Only a change to the header's layout can change where it truncates; a color change
        // keeps the cut it has.
        if attributes.header.isLayoutEqual(to: oldValue.header) {
          updateTextViewContent(oldAttributes: oldValue)
        } else {
          invalidateDisplayedHeader()
        }
      }
    }

    /// The language (BCP 47 format) of narrator to use when reading content in accessibility VoiceOver mode.
    ///
    /// If `nil`, the user's system language is used.
    public var language: String? {
      didSet {
        textView.accessibilityLanguage = language
      }
    }

    /// The object responsible for styling the text view.
    private let styler: any ModalTextStyling

    private let textView: UITextView = {
      let textView = UITextView()

      // Override defaults
      textView.backgroundColor = .clear
      // tvOS text views are never editable and the property does not exist there.
      #if !os(tvOS)
        textView.isEditable = false
      #endif
      textView.isSelectable = false
      textView.adjustsFontForContentSizeCategory = true

      // Don't allow scrolling; the textview's parent (a scrollview) will control that.
      // This will force the textView to render its full content height,
      // and the textViewContainer can then take that as its content and scroll it for us.
      // (This hot tip brought to you by https://archive.is/fMUR7 and many other results.)
      textView.isScrollEnabled = false

      // Layout defaults
      textView.setContentCompressionResistancePriority(.required, for: .vertical)
      textView.setContentHuggingPriority(.required, for: .vertical)

      return textView
    }()

    /// The text currently drawn, header and message included.
    var displayedText: String { textView.text }

    /// The accessibility label VoiceOver reads for the text.
    var textAccessibilityLabel: String? { textView.accessibilityLabel }

    var heightConstraint: NSLayoutConstraint!

    /// Caps the text at the view's visible height.
    ///
    /// This is what makes the text container run out of room, so TextKit truncates. Inactive
    /// unless ``truncatesOverflowingText`` is set.
    var truncationHeightConstraint: NSLayoutConstraint!

    /// Truncates the text with an ellipsis when it does not fit, instead of letting it overflow.
    ///
    /// Off by default. On the platforms where the view scrolls, overflowing text stays reachable by
    /// scrolling and truncating it would hide content. tvOS has no way to scroll a text block — it
    /// has no touch, and the focus engine only scrolls to reach focusable subviews — so the tvOS
    /// modal turns this on and the text ends in an ellipsis instead of being cut mid-line.
    public var truncatesOverflowingText: Bool = false {
      didSet {
        guard truncatesOverflowingText != oldValue else { return }
        applyTruncation()
      }
    }

    /// The maximum number of lines the header may take, or `nil` for no limit.
    ///
    /// A header longer than the limit ends in an ellipsis.
    public var headerLineLimit: Int? = nil {
      didSet {
        guard headerLineLimit != oldValue else { return }
        invalidateDisplayedHeader()
      }
    }

    /// The header cut down to ``headerLineLimit``, or `nil` when it is shown as is.
    private var displayedHeader: String?

    /// The text width ``displayedHeader`` was computed for.
    private var displayedHeaderWidth: CGFloat = 0

    /// Drops the cut header so the next layout pass computes it again.
    private func invalidateDisplayedHeader() {
      displayedHeader = nil
      displayedHeaderWidth = 0
      updateTextViewContent()
      setNeedsLayout()
    }

    /// Applies the current ``truncatesOverflowingText`` value to the text view.
    private func applyTruncation() {
      textView.textContainer.lineBreakMode =
        truncatesOverflowingText ? .byTruncatingTail : .byWordWrapping

      // The text view's compression resistance is what makes it grow to its full content height
      // for the scroll view to scroll. Truncating needs the opposite: let it be capped.
      textView.setContentCompressionResistancePriority(
        truncatesOverflowingText ? .defaultLow : .required,
        for: .vertical
      )

      truncationHeightConstraint.isActive = truncatesOverflowingText
      isScrollEnabled = !truncatesOverflowingText

      setNeedsLayout()
    }

    // MARK: - Initialization

    /// Creates and returns a modal text view.
    /// - Parameters:
    ///   - header: The header string.
    ///   - message: The message string.
    ///   - attributes: The attributes for customization.
    ///   - language: The language (BCP 47 format) of narrator to use when reading content in accessibility
    ///   VoiceOver mode. Defaults to using the user's system language.
    ///   - styler: The object responsible for styling the text view. Defaults to `ModalTextStyler`.
    internal init(
      header: String,
      message: String,
      attributes: Attributes,
      language: String? = nil,
      styler: any ModalTextStyling
    ) {
      self.header = header
      self.message = message
      self.attributes = attributes
      self.language = language
      self.styler = styler

      super.init(frame: .zero)

      // Hierarchy
      textView.addAccessibilityAltText(textView.text)
      addSubview(textView)

      // Constraints
      textView.anchors.top.equal(anchors.topMargin)
      textView.anchors.bottom.equal(anchors.bottomMargin)
      textView.anchors.edges.pin(to: layoutMarginsGuide, axis: .horizontal)
      textView.anchors.height.lessThanOrEqual(layoutMarginsGuide.anchors.height)
        .priority = .defaultHigh
      heightConstraint = textView.anchors.height.equal(layoutMarginsGuide.anchors.height)
      heightConstraint.priority = .defaultLow

      // `frameLayoutGuide` is the view's own bounds rather than its scrollable content, so this
      // caps the text at what is actually visible. See `truncatesOverflowingText`.
      truncationHeightConstraint = textView.anchors.height.lessThanOrEqual(
        frameLayoutGuide.anchors.height
      )
      truncationHeightConstraint.isActive = false
    }

    /// Creates and returns a modal text view.
    /// - Parameters:
    ///   - header: The header string.
    ///   - message: The message string.
    ///   - attributes: The attributes for customization.
    ///   - language: The language (BCP 47 format) of narrator to use when reading content in accessibility
    ///   VoiceOver mode. Defaults to using the user's system language.
    public convenience init(
      header: String,
      message: String,
      attributes: Attributes,
      language: String? = nil
    ) {
      self.init(
        header: header,
        message: message,
        attributes: attributes,
        language: language,
        styler: ModalTextStyler()
      )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
      fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Layout

    public override func layoutSubviews() {
      super.layoutSubviews()
      updateDisplayedHeader()
    }

    private func updateDisplayedHeader() {
      let width = textContainerWidth
      guard headerLineLimit != nil, width > 0, width != displayedHeaderWidth else { return }
      displayedHeaderWidth = width
      displayedHeader = truncatedHeader(containerWidth: width)
      updateTextViewContent()
    }

    /// The width the text view's text container lays text out in.
    private var textContainerWidth: CGFloat {
      textView.bounds.width - textView.textContainerInset.left - textView.textContainerInset.right
    }

    /// The header cut down, with a trailing ellipsis, to fit ``headerLineLimit`` lines. `nil` when
    /// the header already fits or there is no limit.
    ///
    /// The header and the message share one text view, and its text container only places an
    /// ellipsis where the whole block runs out of room So the header is laid out in a container that limits it to
    /// ``headerLineLimit`` lines, and cut where TextKit puts the ellipsis.
    private func truncatedHeader(containerWidth: CGFloat) -> String? {
      guard let lineLimit = headerLineLimit, lineLimit > 0 else { return nil }

      // A single-line header must not contain hard line breaks: flatten them so the text is cut
      // by width, not by paragraph structure.
      let source = lineLimit == 1 ? Self.singleLine(header) : header

      let container = NSTextContainer(
        size: CGSize(width: containerWidth, height: .greatestFiniteMagnitude)
      )
      container.lineFragmentPadding = textView.textContainer.lineFragmentPadding
      container.maximumNumberOfLines = lineLimit
      container.lineBreakMode = .byTruncatingTail

      let layoutManager = NSLayoutManager()
      layoutManager.addTextContainer(container)
      let storage = NSTextStorage(
        attributedString: styler.headerText(source, attributes: attributes)
      )
      storage.addLayoutManager(layoutManager)
      layoutManager.ensureLayout(for: container)

      var truncatedGlyphRange = NSRange(location: NSNotFound, length: 0)
      layoutManager.enumerateLineFragments(
        forGlyphRange: NSRange(location: 0, length: layoutManager.numberOfGlyphs)
      ) { _, _, _, lineGlyphRange, _ in
        let range = layoutManager.truncatedGlyphRange(
          inLineFragmentForGlyphAt: lineGlyphRange.location
        )
        if range.location != NSNotFound { truncatedGlyphRange = range }
      }
      guard truncatedGlyphRange.location != NSNotFound else {
        // Fits once flattened, but the original still has line breaks to remove.
        return source == header ? nil : source
      }

      let cutIndex = layoutManager.characterIndexForGlyph(at: truncatedGlyphRange.location)
      let kept = (source as NSString).substring(to: cutIndex)
      return kept.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }

    /// The text with its line breaks replaced by single spaces.
    private static func singleLine(_ text: String) -> String {
      text.components(separatedBy: .newlines)
        .map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty }
        .joined(separator: " ")
    }

    // MARK: - Attributes

    /// The attributes supported by the modal text view.
    public struct Attributes: Sendable {
      /// The style for the header.
      public var header = TextStyle()

      /// The style for the message.
      public var message = TextStyle()

      /// The spacing between the header and message.
      public var headerMessageSpacing = 10.0
    }

    /// The style for displaying text in the modal text view.
    public struct TextStyle: Sendable {
      /// The text color.
      public var color: UIColor = .brazeLabel

      /// The text font.
      public var font: UIFont = UIFont()

      /// The text alignment.
      public var alignment: NSTextAlignment = .natural

      /// The text line spacing (default: `nil`).
      public var lineSpacing: CGFloat? = nil

      /// The maximum line height (default: `0.0`).
      public var maxLineHeight: CGFloat = 0.0

      /// The minimum line height (default: `0.0`).
      public var minLineHeight: CGFloat = 0.0

      /// The line height multiple (default: `0.0`).
      public var lineHeightMultiple: CGFloat = 0.0
    }

    // MARK: - Content Updates

    private func updateTextViewContent(oldAttributes: Attributes? = nil) {
      styler.apply(
        to: textView,
        header: displayedHeader ?? header,
        message: message,
        attributes: attributes,
        oldAttributes: oldAttributes
      )
      if displayedHeader != nil {
        textView.addAccessibilityAltText("\(header)\n\(message)")
      }
    }

  }

}

// MARK: - Extensions

// These convenience initializers read their values from `ModalView.Attributes`, which belongs to
// the iOS modal view. The tvOS modal view builds its `Attributes` from
// `TVModalView.Attributes` instead — see `InAppMessageUITVModalView.swift`.
#if !os(tvOS)

  extension BrazeInAppMessageUI.ModalTextView {

    /// Creates and returns a modal text view suitable for modal and full in-app messages.
    /// - Parameters:
    ///   - modal: The modal in-app message.
    ///   - attributes: The text view attributes.
    ///   - traitCollection: The current trait collection.
    public convenience init(
      modal: Braze.InAppMessage.Modal,
      attributes: BrazeInAppMessageUI.ModalView.Attributes,
      traitCollection: UITraitCollection
    ) {
      self.init(
        header: modal.header,
        message: modal.message,
        attributes: .init(modal: modal, attributes: attributes, traitCollection: traitCollection),
        language: modal.language
      )
    }

  }

  extension BrazeInAppMessageUI.ModalTextView.Attributes {

    /// Creates and returns a modal text view attributes struct from a modal in-app message.
    /// - Parameters:
    ///   - modal: The modal in-app message.
    ///   - attributes: The text view attributes.
    ///   - traitCollection: The current trait collection.
    public init(
      modal: Braze.InAppMessage.Modal,
      attributes: BrazeInAppMessageUI.ModalView.Attributes,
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
