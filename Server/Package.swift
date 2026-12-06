// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Server",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "Observations",
            targets: ["Observations"]
        ),
        .library(
            name: "MarineInstitute",
            targets: ["MarineInstitute"]
        ),
        .library(
            name: "Portus",
            targets: ["Portus"]
        ),
        .library(
            name: "DMI",
            targets: ["DMI"]
        ),
        .library(
            name: "ObservationStore",
            targets: ["ObservationStore"]
        ),
        .library(
            name: "ValkeyStore",
            targets: ["ValkeyStore"]
        ),
        .library(
            name: "Composition",
            targets: ["Composition"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.28.1"),
        .package(url: "https://github.com/valkey-io/valkey-swift", from: "1.6.0"),
        .package(url: "https://github.com/swift-server/swift-service-lifecycle.git", from: "2.8.0"),
        .package(url: "https://github.com/apple/swift-log.git", from: "1.5.0"),
        .package(path: "../Core"),
    ],
    targets: [
        .target(
            name: "Observations"
        ),
        .testTarget(
            name: "ObservationsTests",
            dependencies: ["Observations"]
        ),
        .target(
            name: "MarineInstitute",
            dependencies: ["Observations"]
        ),
        .testTarget(
            name: "MarineInstituteTests",
            dependencies: ["MarineInstitute", "Observations"]
        ),
        .target(
            name: "Portus",
            dependencies: ["Observations"]
        ),
        .testTarget(
            name: "PortusTests",
            dependencies: ["Portus", "Observations"]
        ),
        .target(
            name: "DMI",
            dependencies: ["Observations"]
        ),
        .testTarget(
            name: "DMITests",
            dependencies: ["DMI", "Observations"]
        ),
        .target(
            name: "ObservationStore",
            dependencies: ["Observations"]
        ),
        .testTarget(
            name: "ObservationStoreTests",
            dependencies: ["ObservationStore", "Observations"]
        ),
        .target(
            name: "ValkeyStore",
            dependencies: [
                "ObservationStore",
                .product(name: "Valkey", package: "valkey-swift"),
            ]
        ),
        .testTarget(
            name: "ValkeyStoreTests",
            dependencies: ["ValkeyStore", "ObservationStore"]
        ),
        .target(
            name: "Composition",
            dependencies: [
                "Observations",
                "ObservationStore",
                .product(name: "DomainTypes", package: "Core"),
            ]
        ),
        .testTarget(
            name: "CompositionTests",
            dependencies: [
                "Composition",
                "Observations",
                "ObservationStore",
                .product(name: "DomainTypes", package: "Core"),
            ]
        ),
        .target(
            name: "App",
            dependencies: [
                "Composition",
                "DMI",
                "MarineInstitute",
                "ObservationStore",
                "Observations",
                "Portus",
                "ValkeyStore",
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "DomainTypes", package: "Core"),
                .product(name: "Logging", package: "swift-log"),
                .product(name: "ServiceLifecycle", package: "swift-service-lifecycle"),
            ]
        ),
        .executableTarget(
            name: "Server",
            dependencies: ["App"]
        ),
        .testTarget(
            name: "AppTests",
            dependencies: [
                "App",
                "ObservationStore",
                "Observations",
                .product(name: "HummingbirdTesting", package: "hummingbird"),
                .product(name: "DomainTypes", package: "Core"),
            ]
        ),
    ]
)
