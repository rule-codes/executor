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
        .library(name: "Executor Job Priority", targets: ["Executor Job Priority"]),

        .library(
            name: "Executor Primitive",
            targets: ["Executor Primitive"]
        ),
        .library(
            name: "Executor Job",
            targets: ["Executor Job"]
        ),
        .library(
            name: "Executor Shutdown",
            targets: ["Executor Shutdown"]
        ),
        .library(
            name: "Executor Wait",
            targets: ["Executor Wait"]
        ),

        .library(
            name: "Executor Job Queue",
            targets: ["Executor Job Queue"]
        ),
        .library(
            name: "Executor Job Deque",
            targets: ["Executor Job Deque"]
        ),

        .library(
            name: "Executor Hosted",
            targets: ["Executor Hosted"]
        ),
        .library(
            name: "Executor",
            targets: ["Executor"]
        ),
        .library(
            name: "Executor Test Support",
            targets: ["Executor Test Support"]
        ),
    ],
    traits: [
        .trait(name: "Clock", description: "Deadline-ordered job scheduling.")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/heap", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/buffer-ring",
            branch: "main"
        ),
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
        .package(url: "https://github.com/rule-codes/buffer", branch: "main"),
        .package(url: "https://github.com/rule-codes/buffer-linear", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory-allocation", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership-shared", branch: "main"),
        .package(url: "https://github.com/rule-codes/storage", branch: "main", traits: ["Generational", "Memory"]),
        .package(url: "https://github.com/rule-codes/store", branch: "main"),
    ],
    targets: [
        .target(
            name: "Executor Job Priority",
            dependencies: [
                .target(name: "Executor Job", condition: .when(traits: ["Clock"])),
                .product(name: "Clock", package: "clock"),
                .product(name: "Heap", package: "heap"),
                .product(name: "Index", package: "index"),
                .product(name: "Memory Allocator Protocol", package: "memory-allocation"),
            ]
        ),

        .target(
            name: "Executor Primitive",
            dependencies: []
        ),
        .target(
            name: "Executor Job",
            dependencies: [
                .target(name: "Executor Primitive")
            ]
        ),
        .target(
            name: "Executor Shutdown",
            dependencies: [
                .target(name: "Executor Primitive")
            ]
        ),
        .target(
            name: "Executor Wait",
            dependencies: [
                .target(name: "Executor Primitive")
            ]
        ),

        .target(
            name: "Executor Job Queue",
            dependencies: [
                .target(name: "Executor Job"),
                .product(name: "Buffer Ring Primitive", package: "buffer-ring"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Index", package: "index"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear Primitive", package: "buffer-linear"),
                .product(name: "Buffer Linear Bounded Primitive", package: "buffer-linear"),
                .product(name: "Memory Allocator Pool", package: "memory-allocation"),
                .product(name: "Memory Pool", package: "memory-allocation"),
                .product(name: "Memory Allocator", package: "memory-allocation"),
                .product(name: "Memory Allocator Protocol", package: "memory-allocation"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Ownership Shared Primitive", package: "ownership-shared"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Store", package: "store"),
            ]
        ),

        .target(
            name: "Executor Job Deque",
            dependencies: [
                .target(name: "Executor Job"),
                .product(name: "Index", package: "index"),
            ]
        ),

        .target(
            name: "Executor Hosted",
            dependencies: [
                .target(name: "Executor Primitive"),
                .target(name: "Executor Job"),
                .target(name: "Executor Job Queue"),
            ]
        ),

        .target(
            name: "Executor",
            dependencies: [
                .target(name: "Executor Hosted"),
                .target(name: "Executor Primitive"),
                .target(name: "Executor Job"),
                .target(name: "Executor Shutdown"),
                .target(name: "Executor Wait"),
                .target(name: "Executor Job Queue"),
                .target(name: "Executor Job Deque"),
                .target(name: "Executor Job Priority", condition: .when(traits: ["Clock"])),

            ]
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
                .target(name: "Executor Job Priority", condition: .when(traits: ["Clock"])),
                .product(name: "Clock", package: "clock"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    let ecosystem: [SwiftSetting] = [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableExperimentalFeature("Lifetimes"),
        .enableUpcomingFeature("InferIsolatedConformances"),
    ]

    let package: [SwiftSetting] = [
        .define(
            "KERNEL_AVAILABLE",
            .when(platforms: [
                .macOS, .iOS, .tvOS, .watchOS, .visionOS,
                .linux, .windows, .android, .openbsd,
            ])
        )
    ]

    target.swiftSettings = (target.swiftSettings ?? []) + ecosystem + package
}
