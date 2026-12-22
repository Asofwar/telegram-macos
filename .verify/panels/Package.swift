// swift-tools-version:5.9
import PackageDescription
let services = Target.Dependency.product(name: "PlatformServices", package: "PlatformServices")
let package = Package(
    name: "PanelsCheck",
    platforms: [.macOS(.v11)],
    dependencies: [.package(path: "../packages/PlatformServices")],
    targets: [
        .target(name: "FeatureNavigation"),
        .target(name: "TelegramMedia", dependencies: [services]),
        .target(name: "TelegramTheme", dependencies: [services]),
        .target(name: "FeatureScreensUI", dependencies: ["FeatureNavigation", "TelegramMedia", "TelegramTheme", services]),
        .testTarget(name: "FeatureScreensUITests", dependencies: ["FeatureScreensUI", "FeatureNavigation", "TelegramMedia", services]),
    ]
)
