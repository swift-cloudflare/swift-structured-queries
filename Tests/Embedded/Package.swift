// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "EmbeddedTests",
  platforms: [.macOS(.v15)],
  dependencies: [
    .package(name: "swift-structured-queries", path: "../..")
  ],
  targets: [
    .executableTarget(
      name: "EmbeddedTests",
      dependencies: [
        .product(name: "StructuredQueriesSQLite", package: "swift-structured-queries")
      ],
      linkerSettings: [
        // Embedded Swift keeps the Unicode tables that strings need in a separate library.
        .linkedLibrary("swiftUnicodeDataTables", .when(platforms: [.wasi]))
      ]
    )
  ],
  swiftLanguageModes: [.v6]
)
