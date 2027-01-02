// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "commonmark",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "CommonMark", targets: ["CommonMark"]),
        .library(name: "CommonMark Test Support", targets: ["CommonMark Test Support"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ascii", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/parser", branch: "main"),
        .package(url: "https://github.com/rule-codes/text", branch: "main"),
        .package(url: "https://github.com/rule-codes/whatwg-html", branch: "main"),
    ],
    targets: [
        .target(
            name: "CommonMark",
            dependencies: [
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Parser", package: "parser"),
                .product(name: "Text", package: "text"),
                .product(name: "WHATWG HTML", package: "whatwg-html"),
                .product(name: "WHATWG HTML Named Character References", package: "whatwg-html"),
            ]
        ),
        .target(
            name: "CommonMark Test Support",
            dependencies: [
                .target(name: "CommonMark"),
                .product(name: "Byte Test Support", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "CommonMark Tests",
            dependencies: [
                .target(name: "CommonMark"),
                .target(name: "CommonMark Test Support"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Text", package: "text"),
                .product(name: "WHATWG HTML", package: "whatwg-html"),
                .product(name: "WHATWG HTML Tokenizer", package: "whatwg-html"),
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
