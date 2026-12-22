set -e
P=$1
here=$(cd "$(dirname "$0")" && pwd)
cd "$here"
{ sed -n '/^public struct SaveMediaDestination/,/^}/p' "$P/TelegramMedia/Sources/MediaFetchPolicy/MediaFileSaving/FileSaveActions.swift"; echo 'enum FileQuarantine { static func mark(_ path: String) {} }'; echo 'enum MediaBoxContent { static func copyItem(atPath from: String, toPath to: String) throws { try FileManager.default.copyItem(atPath: from, toPath: to) } }'; } > body.txt
{ echo 'import Foundation'; cat body.txt; } > Sources/TelegramMedia/Destination.swift
cp "$P/FeatureScreensUI/Sources/FeatureScreensUI/FilePanels/FilePanels.swift" "$P/FeatureScreensUI/Sources/FeatureScreensUI/FilePanels/FilePanelsHooks.swift" Sources/FeatureScreensUI/
cp "$P/FeatureScreensUI/Tests/FeatureScreensUITests/FilePanels/FilePanelsTests.swift" Tests/FeatureScreensUITests/
rm -f ../packages body.txt
ln -s "$P" ../packages
