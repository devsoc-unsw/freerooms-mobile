// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
  name: "FreeroomsKit",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
    .tvOS(.v17),
    .watchOS(.v10),
    .visionOS(.v1),
  ],
  products: [
    // Products define the executables and libraries a package produces, making them visible to other packages.
    .library(
      name: "FreeroomsCore",
      targets: coreTargets
    ),
    .library(
      name: "FreeroomsUI",
      targets: uiTargets
    ),
    .library(
      name: "FreeroomsKit",
      targets: allTargets
    ),
  ],
  dependencies: [
    .package(path: "../DevSocAPI"),
    .package(url: "https://github.com/avdn-dev/VISOR.git", from: "13.4.0"),
    .package(url: "https://github.com/apollographql/apollo-ios", from: "2.5.0"),
  ],
  targets: [
    // Targets are the basic building blocks of a package, defining a module or a test suite.
    // Targets can depend on other targets in this package and products from dependencies.
    .target(
      name: "FreeroomsModels",
      path: "Sources/Models",
    ),
    .target(
      name: "FreeroomsServices",
      dependencies: [
        .target(name: "FreeroomsModels"),
      ],
      path: "Sources/Services",
    ),
    .target(
      name: "FreeroomsViewModels",
      dependencies: coreTargets.map { .target(name: $0) },
      path: "Sources/ViewModels",
    ),
    .target(
      name: "FreeroomsViews",
      dependencies: coreTargets.map { .target(name: $0) } + [
        .target(name: "FreeroomsViewModels")
      ],
      path: "Sources/Views",
    ),
  ]
)

// MARK: - Target Groups

let coreTargets: [String] = [
  "FreeroomsModels",
  "FreeroomsServices",
]

let uiTargets: [String] = [
  "FreeroomsViewModels",
  "FreeroomsViews",
]

let allTargets: [String] = coreTargets + uiTargets

// MARK: - Swift Settings

var swiftSettings: [SwiftSetting] {
  [
    .strictMemorySafety(),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("ImmutableWeakCaptures"),
  ]
}

for target in package.targets {
  target.swiftSettings = (target.swiftSettings ?? []) + swiftSettings
}
