// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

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

// MARK: - Package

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
      targets: coreTargets + ["FreeroomsCore"]
    ),
    .library(
      name: "FreeroomsUI",
      targets: uiTargets + ["FreeroomsUI"]
    ),
    .library(
      name: "FreeroomsKit",
      targets: allTargets + ["FreeroomsKit"]
    ),
  ],
  dependencies: [
    .package(path: "../DevSocAPI"),
    .package(url: "https://github.com/avdn-dev/VISOR.git", from: "13.4.0"),
    .package(url: "https://github.com/apollographql/apollo-ios", from: "2.6.0"),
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
        .target(name: "FreeroomsCompatability"),
        .target(name: "FreeroomsViewModels"),
        // External
        .product(name: "VISOR", package: "VISOR"),
        .product(name: "VISORObservation", package: "VISOR"),
      ],
      path: "Sources/Views",
    ),
    
    // MARK: Umbrella
    
    .target(
      name: "FreeroomsCore",
      dependencies: coreTargets.map { .target(name: $0) },
      path: "UmbrellaTargets/Core",
    ),
    .target(
      name: "FreeroomsUI",
      dependencies: uiTargets.map { .target(name: $0) },
      path: "UmbrellaTargets/UI",
    ),
    .target(
      name: "FreeroomsKit",
      dependencies: allTargets.map { .target(name: $0) },
      path: "UmbrellaTargets/Kit",
    ),
    
  ]
)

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
