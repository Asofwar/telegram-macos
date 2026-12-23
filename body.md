Part of #1542.

## Key change

`VideoCameraStructures.swift` no longer imports CoreGraphics. `VideoCameraRecordingStatus` now carries its thumbnail as the existing `PlatformImage` instead of `CGImage`.

- `VideoRecorderPipeline` wraps the picture when it sets the status. It imports `PlatformMac` for that. Its public `thumbnail` doesn't change.
- `VideoRecorderSession` reads `cgImage` back where it shows or saves the picture. It imports `LoomAppKit`, which `FeatureScreensUI` already depends on.
- `MediaRecorder` declares `PlatformServices` and `PlatformMac`.
- `MediaRecorderUITests` wraps its picture the same way.

## Reason

The state of a video message recording needs no Apple type. `PlatformImage` compares by the identity of the picture it wraps, so two statuses are equal in the same cases as before, and `statePromise` skips the same repeats.

## Screenshot/video result (before/after)

No visible change.

`VideoCameraRecordingStatusTests` is new. It checks that `madeThumbnail`, `stopped` and `finishRecording` are equal only for the same picture.

| Where | What ran | Result |
| --- | --- | --- |
| Linux | the changed `VideoCameraStructures.swift` and the new test | 10 assertions, 0 failures |
| macOS 27.2, Swift 6.4.2 | the same, with real `CGImage`s through `PlatformMac`, plus the edited lines of the other three Swift files | 14 assertions, 0 failures |

`lint-platform`, `lint-native-ui` and `lint-portable --ci` pass.

Limits: `MediaRecorder` and `FeatureScreensUI` can't be built whole from public sources. On macOS, the edited lines of `VideoRecorderPipeline.swift`, `VideoRecorderSession.swift` and `MediaRecorderUITests.swift` were compiled with each file's own import list, against the real `PlatformServices`, `PlatformMac` and `LoomUI`. The other modules, XCTest and `AudioWaveform` were small stand-ins. The full packages and their test suites were not built, and no video message was recorded.

## Confirmation

- [ ] I confirm that I have tested the affected behavior and verified that it works properly, or verified the content and links for a documentation-only change.
