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
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.0/BrazeKit.zip",
      checksum: "35c5b027677e72b1603b9747e5f8f06b404ed6fdd52f44b2441cbc56bf941367"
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
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.0/BrazeLocation.zip",
      checksum: "ec5cfa952970af994e9460531a4ed0487ef39f525a5e48b047db9668f5996754"
    ),
    .binaryTarget(
      name: "BrazeNotificationService",
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.0/BrazeNotificationService.zip",
      checksum: "b41475703b18c88f29342ab542ee0cd0a725a3747251fb3ef5a8245b62290419"
    ),
    .binaryTarget(
      name: "BrazePushStory",
      url: "https://github.com/braze-inc/braze-swift-sdk/releases/download/20.0.0/BrazePushStory.zip",
      checksum: "d83b9613e758a67fd0fb995853bff3066a2e5e75c79ca693ea4b46b31aa71110"
    ),
  ]
)
