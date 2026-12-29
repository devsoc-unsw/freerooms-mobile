// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

// MARK: - Target Groups

let coreTargets: [String] = [
  "FreeroomsCompatability",
  "FreeroomsModels",
  "FreeroomsServices",
]

let uiTargets: [String] = [
  "FreeroomsViewModels",
  "FreeroomsViews",
]

let integrationTargets: [String] = [
  "FreeroomsIntegration",
]

let allTargets: [String] = coreTargets + uiTargets + integrationTargets

// MARK: - Package

let package = Package(
  name: "FreeroomsKit",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
    .watchOS(.v10),
    .visionOS(.v2),
    .tvOS(.v17),
    .macCatalyst(.v17),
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
      name: "FreeroomsIntegration",
      type: .dynamic,
      targets: integrationTargets
    ),
    .library(
      name: "FreeroomsKit",
      type: .dynamic,
      targets: allTargets
    ),
  ],
  dependencies: [
    .package(path: "../DevSocAPI"),
    .package(url: "https://github.com/avdn-dev/VISOR.git", from: "13.5.0"),
    .package(url: "https://github.com/apollographql/apollo-ios", from: "2.6.0"),
    .package(url: "https://github.com/apple/swift-async-algorithms.git", from: "1.1.7"),
    .package(url: "https://github.com/apple/swift-collections.git", from: "1.7.8"),
    .package(url: "https://github.com/swiftlang/swift-docc-plugin.git", from: "1.5.0"),
    .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.2"),
  ],
  targets: [
    // Targets are the basic building blocks of a package, defining a module or a test suite.
    // Targets can depend on other targets in this package and products from dependencies.
    
    // MARK: Freerooms Specific
    .target(
      name: "FreeroomsCompatability",
      path: "Sources/Compatability",
    ),
    .target(
      name: "FreeroomsModels",
      path: "Sources/Models",
    ),
    .target(
      name: "FreeroomsServices",
      dependencies: [
        // Internal
        .target(name: "FreeroomsModels"),
        .target(name: "FreeroomsCompatability"),
        .product(name: "DevSocAPI", package: "DevSocAPI"),
        // External
        .product(name: "Apollo", package: "apollo-ios"),
        .product(name: "ApolloSQLite", package: "apollo-ios"),
        .product(name: "VISOR", package: "VISOR"),
        .product(name: "VISORObservation", package: "VISOR"),
        .product(name: "VISORTestDoubles", package: "VISOR"),
      ],
      path: "Sources/Services",
    ),
    .target(
      name: "FreeroomsViewModels",
      dependencies: coreTargets.map { .target(name: $0) } + [
        // External
        .product(name: "VISOR", package: "VISOR"),
        .product(name: "VISORObservation", package: "VISOR"),
      ],
      path: "Sources/ViewModels",
    ),
    .target(
      name: "FreeroomsViews",
      dependencies: coreTargets.map { .target(name: $0) } + [
        // Internal
        .target(name: "FreeroomsViewModels"),
        // External
        .product(name: "VISOR", package: "VISOR"),
        .product(name: "VISORObservation", package: "VISOR"),
      ],
      path: "Sources/Views",
      resources: [
        .copy("Resources/TT Commons Pro Trial Variable.ttf"),
      ]
    ),
    .target(
      name: "FreeroomsIntegration",
      dependencies: coreTargets.map { .target(name: $0) } + [
        // Internal
        .target(name: "FreeroomsViewModels"),
      ],
      path: "Sources/Integration"
    ),
    
    // MARK: Utility
    .executableTarget(
      name: "ServicesCLI",
      dependencies: coreTargets.map { .target(name: $0) } + [
        // External
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]
    ),
    
    // MARK: Tests
    .testTarget(
      name: "FreeroomsModelsTests",
      dependencies: [
        .target(name: "FreeroomsModels"),
      ],
      path: "Tests/Models",
    ),
    
  ]
)

// MARK: - Swift Settings

var swiftSettings: [SwiftSetting] {
  [
    // Language Features
    .strictMemorySafety(),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("ImmutableWeakCaptures"),
    
    // Defines
    .define("FREEROOMS_INCLUDE_PREVIEW_DATA", .when(configuration: .debug)),
  ]
}

for target in package.targets {
  let targetSettings = target.swiftSettings ?? []
  target.swiftSettings = targetSettings + swiftSettings
}
