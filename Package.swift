// swift-tools-version:5.10

import PackageDescription

let package = Package(
  name: "braze-swift-sdk",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v15),
    .macCatalyst(.v16),
    .tvOS(.v15),
    .visionOS(.v1)
  ],
  products: [
    .library(
      name: "BrazeKit",
      targets: ["BrazeKit"]
    ),
    .library(
      name: "BrazeUI",
      targets: ["BrazeUI"]
    ),
    .library(
      name: "BrazeLocation",
      targets: ["BrazeLocation"]
    ),
    .library(
      name: "BrazeNotificationService",
      targets: ["BrazeNotificationService"]
    ),
    .library(
      name: "BrazePushStory",
      targets: ["BrazePushStory"]
    ),
  ],
  dependencies: [
    /* ${dependencies-start} */
    /* ${dependencies-end} */
  ],
  targets: [
    .binaryTarget(
      name: "BrazeKit",
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.1/BrazeKit.zip",
      checksum: "1edfed79ddba085e05c188a8a559216b6775f3cf2d6b32d76a5e3d60435d574d"
    ),
    .target(
      name: "BrazeUI",
      dependencies: [
        .target(name: "BrazeKit"),
      ],
      resources: [.process("Resources")]
    ),
    .binaryTarget(
      name: "BrazeLocation",
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.1/BrazeLocation.zip",
      checksum: "21c780b9c1aa40c44f8c8496648ee82ab78b5a48c73bb3488fca1439c4c7ef06"
    ),
    .binaryTarget(
      name: "BrazeNotificationService",
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.1/BrazeNotificationService.zip",
      checksum: "ba92676f7f98c468c4a0244489cbcc819256c1602719745864e76b2bbfe2283e"
    ),
    .binaryTarget(
      name: "BrazePushStory",
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.1/BrazePushStory.zip",
      checksum: "4dc69e2524bd306e04649fce929ec456f47cd87dc383616b3bbae62d746a5168"
    ),
  ]
)
