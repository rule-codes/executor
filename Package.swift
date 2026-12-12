// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "executor",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Executor", targets: ["Executor"]),
        .library(name: "Executor Test Support", targets: ["Executor Test Support"]),
    ],
    traits: [
        .trait(name: "Clock", description: "Deadline-ordered job scheduling.")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/heap", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/clock",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/deque",
            branch: "main"
        ),

        .package(
            url: "https://github.com/rule-codes/index",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Ring", "Sharing"]),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),
        .package(url: "https://github.com/rule-codes/storage", branch: "main", traits: ["Generational", "Memory"]),
        .package(url: "https://github.com/rule-codes/store", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ordinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/queue", branch: "main"),
    ],
    targets: [
        .target(
            name: "Executor",
            dependencies: [
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Buffer Sharing", package: "buffer"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Clock", package: "clock"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Heap", package: "heap"),
                .product(name: "Index", package: "index"),
                .product(name: "Lock", package: "lock"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Ordinal", package: "ordinal"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Store", package: "store"),
                .target(name: "Executor Shims"),
            ]
        ),
        .target(
            name: "Executor Shims",
            path: "Sources/Executor Shims",
            publicHeadersPath: "include"
        ),
        .target(
            name: "Executor Test Support",
            dependencies: [
                .target(name: "Executor")
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Executor Tests",
            dependencies: [
                .target(name: "Executor"),
                .target(name: "Executor Test Support"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Clock", package: "clock"),
                .product(name: "Index", package: "index"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
