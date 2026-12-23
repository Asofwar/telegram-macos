Part of #1542.

## Key change

`StoryCreationVideoNote.swift` no longer imports AVFoundation. It doesn't need `LoomAppKit` any more either.

- **Portable rules:** `StoryNoteTiming` and `StoryNotePlacement` hold where a video note sits on the story, which frame of it is shown at a given time, how it is cut to the story's range, and how the video is split before, during and after the note. They import only Foundation and are in a new Linux target of `StoriesUI`.
- **AVFoundation:** the composition, its audio mix and the note's frames moved to `StoryVideoCollage.swift`, which already imported AVFoundation and `LoomAppKit`. They make the same calls as before.
- **Shared rule:** a plain video and a collage each worked out the overlap with the note on their own. Both now use `StoryNoteTiming.overlap`.
- **Drafts:** the stored format is the same, and a test checks it. `StoryCreationVideoNote.Placement` and `.Timing` keep their names, so the code that uses them doesn't change.

Rebased onto the synced `loom` (71331a13).

## Reason

The rules of a story's video note were in the same file as its AVFoundation composition, so they couldn't be built or tested off macOS.

## Screenshot/video result (before/after)

No visual change is intended, so there are no pictures.

## Confirmation

| Check | Result |
| --- | --- |
| `StoriesUITests` with `tools/test-linux-parsers` on Linux (Swift 6.2.3) | 17 tests, all new, 0 failures |
| The same portable tests on macOS 27.2.1 (Xcode 27.3), built with Foundation alone | 17 tests, 0 failures |
| Full compile of `StoriesUI` on macOS after the rebase, 60 files | 0 errors |
| `lint-portable`, `lint-native-ui`, `lint-platform`, `lint-libraries` | pass |
| `lint-deps`, `lint-swift-size` | fail on `loom` too, with the same entries; `StoriesUI` grows by 78 source lines |

For the macOS compile, the packages that `StoriesUI` depends on were built as interfaces only, from public Telegram-iOS sources, and two binary modules that aren't in the repository (`LiteHTMLParser`, `NovaEngineFFI`) were empty stand-ins. The local copy of `MediaPlayerCore` also needed `import AudioToolbox` in `MediaPlayerAudioRenderer.swift`; that isn't part of this pull request.

**Not checked:** the app was not built, so nobody opened the story editor with this change. Worth a look: adding a video note to a video and to a collage, moving and trimming it, and reopening a saved draft.

- [ ] I confirm that I have tested the affected behavior and verified that it works properly. Open because the app itself was not run.
