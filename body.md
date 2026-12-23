Part of #1542.

## Key change

`StoryCreationAudioTrack.swift` no longer imports AVFoundation.

- **Portable rules:** `StoryAudioTiming` holds the trim, the volume limits, the check of a stored draft against its file, and which part of the track plays where in the story. `StoryWaveform` turns 16-bit samples into the levels of the waveform. `StoryPhotoVideoSize` gives the size and frame count of the video made from a photo. They import only Foundation and are in the Linux target of `StoriesUI`.
- **AVFoundation:** opening the file, reading samples, inserting the track and writing the photo video moved to `StoryVideoCollage.swift`, which already imported it. The calls are the same as before.
- **Drafts:** the stored format is the same, and a test checks it. `StoryCreationAudioTrack.Timing` keeps its name, so the code that uses it doesn't change.

## Reason

The rules of a story's soundtrack were in the same file as its AVFoundation reader and writer, so they couldn't be built or tested off macOS.

## Screenshot/video result (before/after)

No visual change is intended, so there are no pictures.

## Confirmation

| Check | Result |
| --- | --- |
| `StoriesUITests` with `tools/test-linux-parsers` on Linux (Swift 6.2.3) | 32 tests, 15 of them new, 0 failures |
| The same portable tests on macOS 27.2.1 (Xcode 27.3), built with Foundation alone | 32 tests, 0 failures |
| Full compile of `StoriesUI` on macOS, 61 files | 0 errors; the same 18 warnings as on `loom` |
| `lint-portable`, `lint-native-ui`, `lint-platform`, `lint-libraries` | pass |
| `lint-deps`, `lint-swift-size` | fail on `loom` too; `StoriesUI` grows by 59 source lines |

For the macOS compile, the packages that `StoriesUI` depends on were built as interfaces only, from public Telegram-iOS sources, and two binary modules that aren't in the repository (`LiteHTMLParser`, `NovaEngineFFI`) were empty stand-ins. The local copy of `MediaPlayerCore` also needed `import AudioToolbox` in `MediaPlayerAudioRenderer.swift`; that isn't part of this pull request.

**Not checked:** the app was not built, so nobody opened the story editor with this change. Worth a look: adding music to a video and to a photo, trimming it, changing its volume, and reopening a saved draft.

- [ ] I confirm that I have tested the affected behavior and verified that it works properly. Open because the app itself was not run.
