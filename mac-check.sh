#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
swift --version
[ -e packages/Loom/Package.swift ] || git -c url."https://github.com/".insteadOf=git@github.com: submodule update --init --depth 1 -- packages/Loom
if [ ! -d submodules/telegram-ios/submodules/MosaicLayout ]; then
  rm -rf submodules/telegram-ios
  git init -q submodules/telegram-ios
  (cd submodules/telegram-ios
   git remote add origin https://github.com/TelegramMessenger/Telegram-iOS.git
   git fetch -q --depth 1 --filter=blob:none origin 9dc6a9106a16162e6935e90f8ee39864e4bfd2b1
   git sparse-checkout set submodules/TelegramUI/Components/RichTextEditor submodules/MosaicLayout
   git checkout -q FETCH_HEAD)
fi
cat > packages/TelegramTheme/Package.swift <<'EOF'
// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "TelegramTheme",
    platforms: [.macOS(.v10_13)],
    products: [.library(name: "ThemeInk", targets: ["ThemeInk"])],
    dependencies: [
        .package(name: "Loom", path: "../Loom"),
        .package(name: "LoomTelegram", path: "../LoomTelegram"),
    ],
    targets: [
        .target(name: "ThemeInk",
                dependencies: [.product(name: "LoomCoreShared", package: "Loom"), .product(name: "LoomUI", package: "Loom")],
                exclude: ["Loom"],
                plugins: [.plugin(name: "LoomScreensPlugin", package: "LoomTelegram")]),
    ])
EOF

sed -i '' 's/@available(macOS 12.0, \*)/@available(macOS 10.15, *)/' packages/PlatformMac/Sources/PlatformMac/MacSystemServices.swift
swift build --package-path packages/RichTextEditorViews --target RichTextEditorViews 2>&1 | tee build.log | tail -40
echo "RESULT: RichTextEditorViews compiled"
swift build --build-tests --package-path packages/RichTextEditorViews 2>&1 | tee tests-build.log | tail -40
echo "RESULT: tests compiled"
swift test --skip-build --package-path packages/RichTextEditorViews --filter SyntaxHighlightTests
echo "RESULT: SyntaxHighlightTests passed"
