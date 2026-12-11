// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CouponBook",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "CouponBook", targets: ["CouponBook"]),
        .library(name: "CouponBookCore", targets: ["CouponBookCore"]),
    ],
    targets: [
        .target(
            name: "CouponBookCore",
            resources: [.copy("Resources/catalog.json")]
        ),
        .executableTarget(
            name: "CouponBook",
            dependencies: ["CouponBookCore"]
        ),
        .testTarget(
            name: "CouponBookCoreTests",
            dependencies: ["CouponBookCore"]
        ),
    ]
)
