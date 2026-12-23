#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
root=$PWD
swift --version
if [ "$(uname)" = Darwin ]; then
  [ -e packages/Loom/Package.swift ] || git -c url."https://github.com/".insteadOf=git@github.com: submodule update --init --depth 1 -- packages/Loom
  extra=", .package(name: \"PlatformMac\", path: \"$root/packages/PlatformMac\")"; product=", .product(name: \"PlatformMac\", package: \"PlatformMac\")"; flags="--build-system native"
fi
rm -rf check && mkdir -p check/Sources/{MediaRecorder,TelegramUtils,XCTest,RecordingCheck} && cd check
sources=$root/packages/MediaRecorder
cp $sources/Sources/MediaRecorder/VideoCameraStructures.swift Sources/MediaRecorder/
echo 'public struct AudioWaveform: Equatable { public init() {} }' > Sources/TelegramUtils/Waveform.swift
{ echo 'import Foundation; import Strings; import TelegramUtils'; [ "$(uname)" = Darwin ] && echo 'import CoreGraphics' || echo 'public class CGImage {}'
  awk '/^public struct ChatRecordingPreviewData/,/^}/' $sources/Sources/MediaRecorder/ChatRecordingState.swift; } > Sources/MediaRecorder/Preview.swift
cp $sources/Tests/MediaRecorderTests/VideoCameraRecordingStatusTests.swift Sources/RecordingCheck/
cat > Sources/XCTest/XCTest.swift <<'S'
public var failures = 0
public var assertions = 0
open class XCTestCase { public init() {} }
func check(_ passed: Bool, _ line: UInt) { assertions += 1; if !passed { failures += 1; print("FAILED line \(line)") } }
public func XCTAssertTrue(_ value: Bool, line: UInt = #line) { check(value, line) }
public func XCTAssertFalse(_ value: Bool, line: UInt = #line) { check(!value, line) }
S
{ echo 'import Foundation; import XCTest; import MediaRecorder; import PlatformServices'
  echo 'VideoCameraRecordingStatusTests().testStatusesAreEqualOnlyForTheSameThumbnail()'
  if [ "$(uname)" = Darwin ]; then cat <<'S'
import PlatformMac
import CoreGraphics
func picture() -> CGImage { CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()! }
let one = picture(), two = picture()
XCTAssertTrue(PlatformImage(one).cgImage === one)
XCTAssertTrue(VideoCameraRecordingStatus.stopped(thumb: PlatformImage(one)).isValueEqual(to: .stopped(thumb: PlatformImage(one))))
XCTAssertFalse(VideoCameraRecordingStatus.stopped(thumb: PlatformImage(one)).isValueEqual(to: .stopped(thumb: PlatformImage(two))))
S
  fi
  [ "$(uname)" != Darwin ] || echo 'XCTAssertTrue(statusCases(one, ChatRecordingPreviewData(path: "/tmp/p.mp4", duration: 2, waveform: nil, thumb: nil)))'
  echo 'print("\(assertions) assertions, \(failures) failures"); exit(failures == 0 ? 0 : 1)'; } > Sources/RecordingCheck/main.swift
standins=""; mr=""; rc=""; loom=""
if [ "$(uname)" = Darwin ]; then
  loom=", .package(name: \"Loom\", path: \"$root/packages/Loom\")"
  ui='.product(name: "LoomUI", package: "Loom"), .product(name: "LoomCore", package: "Loom")'; mac='.product(name: "PlatformMac", package: "PlatformMac")'
  for m in SwiftSignalKit TelegramTheme OnDeviceSpeech FeatureNavigation ObjcUtils AppAnalytics ChatModeTypes InputDataUI FoundationUtils LoomTelegramAPI TelegramMedia; do standins="$standins .target(name: \"$m\"),"; done
  mr=", \"SwiftSignalKit\", \"TelegramTheme\", \"OnDeviceSpeech\", \"FeatureNavigation\", \"ObjcUtils\", $ui, $mac"
  standins="$standins .target(name: \"LoomAppKit\", dependencies: [$mac]), .target(name: \"FeatureScreensUI\", dependencies: [\"MediaRecorder\", \"LoomAppKit\", \"AppAnalytics\", \"ChatModeTypes\", \"InputDataUI\", \"FoundationUtils\", \"LoomTelegramAPI\", \"TelegramMedia\", \"SwiftSignalKit\", $ui]),"
  rc=", \"FeatureScreensUI\", \"LoomAppKit\", \"InputDataUI\", \"TelegramMedia\", $ui"
fi
cat > Package.swift <<S
// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "check", platforms: [.macOS(.v11)], dependencies: [.package(name: "PlatformServices", path: "$root/packages/PlatformServices"), .package(name: "Strings", path: "$root/packages/Strings")$extra$loom], targets: [
    $standins .target(name: "TelegramUtils"), .target(name: "XCTest"),
    .target(name: "MediaRecorder", dependencies: ["TelegramUtils", .product(name: "PlatformServices", package: "PlatformServices"), .product(name: "Strings", package: "Strings")$mr]),
    .executableTarget(name: "RecordingCheck", dependencies: ["MediaRecorder", "XCTest", .product(name: "PlatformServices", package: "PlatformServices")$product$rc]),
])
S
if [ "$(uname)" = Darwin ]; then
  P=$sources/Sources/MediaRecorder/VideoRecorderPipeline.swift; F=$root/packages/FeatureScreensUI
  S=$F/Sources/FeatureScreensUI/MediaRecorderUI/VideoRecorderSession.swift; T=$F/Tests/FeatureScreensUITests/MediaRecorderUI/MediaRecorderUITests.swift
  for m in SwiftSignalKit TelegramTheme OnDeviceSpeech FeatureNavigation ObjcUtils AppAnalytics ChatModeTypes InputDataUI FoundationUtils LoomTelegramAPI TelegramMedia; do mkdir -p Sources/$m; echo "public enum ${m}StandIn {}" > Sources/$m/StandIn.swift; done
  mkdir -p Sources/LoomAppKit Sources/FeatureScreensUI
  grep -E '@_exported import Platform(Mac|Services)' $root/packages/LoomAppKit/Sources/LoomAppKit/LoomSignalBridge.swift > Sources/LoomAppKit/Exports.swift
  { grep '^import' $P
    echo 'final class PipelineLines { var status: VideoCameraRecordingStatus = .idle; var thumbnail: CGImage?; var liveUploading: (id: Int64, other: Int)?'
    echo 'func made(_ thumb: CGImage) {'; grep -F 'status = .madeThumbnail(' $P; echo '}'
    echo 'func finish(path: String, resultDuration: Int, isOriginalFile: Bool) {'; grep -F 'self.status = .finishRecording(' $P; echo '}'
    echo 'func stop() {'; grep -F 'self.status = .stopped(' $P; echo '} }'; } > Sources/MediaRecorder/PipelineLines.swift
  { grep '^import' $S
    echo 'struct Preview { func showFinished(_ path: String, thumbnail: CGImage?) {} }'
    echo 'public final class SessionLines { var status: VideoCameraRecordingStatus = .idle; let preview = Preview(); func save(_ image: CGImage) {}'
    echo 'func finished() {'; grep -F 'case let .finishRecording(' $S; grep -F 'preview.showFinished(path' $S; echo '}'
    echo 'func saved() {'; grep -F 'case let .madeThumbnail(' $S; echo 'save(thumbnail) }'
    awk '/static func statusCase\(of/,/^    }/' $S | sed 's/static func/public static func/'; echo '}'; } > Sources/FeatureScreensUI/SessionLines.swift
  { grep '^import' $T | grep -v XCTest; echo 'import FeatureScreensUI'
    echo 'func statusCases(_ img: CGImage, _ paused: ChatRecordingPreviewData) -> Bool { var same = true'
    grep -F 'for (status, exp) in [(.idle' $T; echo 'same = same && SessionLines.statusCase(of: status) == exp }; return same }'; } > Sources/RecordingCheck/ScreenLines.swift
  tail -n 40 Sources/LoomAppKit/Exports.swift Sources/MediaRecorder/PipelineLines.swift Sources/FeatureScreensUI/SessionLines.swift Sources/RecordingCheck/ScreenLines.swift
fi
[ -z "$GENERATE_ONLY" ] || exit 0
swift build $flags --product RecordingCheck > build.log 2>&1 || { grep -E 'error' build.log | head -40; tail -20 build.log; echo "RESULT: build failed"; exit 1; }
"$(swift build $flags --show-bin-path)/RecordingCheck"
echo "RESULT: recording status check passed"
