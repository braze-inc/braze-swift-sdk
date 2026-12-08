import BrazeKit
import UIKit

let readme =
  """
  This sample demonstrates how to use the Braze provided In-App Message UI:

  - AppDelegate.swift:
    - In-app message UI configuration
    - In-app message UI delegate
  - SDWebImageGIFViewProvider.swift:
    - Use SDWebImage to provide GIF support to the Braze UI components
  """

#if os(tvOS)
  @MainActor
  let actions: [(String, String, @MainActor (ReadmeViewController) -> Void)] = [
    ("Present local modal in-app message", "", localModal)
  ]
#else
  @MainActor
  let actions: [(String, String, @MainActor (ReadmeViewController) -> Void)] = [
    ("Present local slideup in-app message", "", localSlideup),
    ("Present local modal in-app message", "", localModal),
  ]
#endif

// MARK: - Internal

#if !os(tvOS)
  @MainActor
  func localSlideup(_ viewController: ReadmeViewController) {
    let slideup: Braze.InAppMessage = .slideup(
      .init(
        graphic: .icon(""),
        message: "Local slideup in-app message"
      )
    )
    AppDelegate.braze?.inAppMessagePresenter?.present(message: slideup)
  }
#endif

@MainActor
func localModal(_ viewController: ReadmeViewController) {
  let modal: Braze.InAppMessage = .modal(
    .init(
      graphic: .icon(""),
      header: "Header text",
      message: "Local modal in-app message"
    )
  )
  AppDelegate.braze?.inAppMessagePresenter?.present(message: modal)
}
