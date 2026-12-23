Part of #1542. Related to #910.

## Key change

`VideoAvatarLoomController.swift` no longer imports AVFoundation.

- **Portable rules:** reading the screen's commands, the crop and trim, which answers are still current, the playhead position, preview replies and image names are in `VideoAvatarCommand.swift` and `VideoAvatarRequests.swift`. They are in the package's Linux target, next to `VideoAvatarGeneratorState`.
- **Player and media:** `EditedAvatarVideo` in `EditedAvatarVideoComposition.swift`, which already imported AVFoundation, owns the asset, the player and the compositions. It makes thumbnails, covers and the export with the same calls as before.
- **Player layer:** it is hosted by the shared `LoomSizedLayer`, so the file's own layer wrapper is gone.
- `selectVideoAvatar` loses its `quality` parameter. No caller passed it, and the medium quality preset stays.

`EditedAvatarVideoRange` and `EditedAvatarVideoExport.swift` are not touched, so output timing and video writing stay as they are, as #910 asks.

## Reason

The rules of the video avatar screen were in the same class as its AVPlayer, so they couldn't be built or tested off macOS.

## Screenshot/video result (before/after)

No visual change is intended, so there are no pictures.

## Confirmation

Linux (Swift 6.2.3) and macOS 27.2.1 on Apple silicon (Xcode 27.3):

| Check | Result |
| --- | --- |
| `AvatarEditorUITests` on Linux | 11 tests, 8 of them new, 0 failures |
| The same portable tests on macOS | 11 tests, 0 failures |
| Full compile of `AvatarEditorUI` on macOS | 0 errors, 0 warnings |
| Stand-ins for the app's three calls of `selectVideoAvatar` | 0 errors |
| `lint-portable`, `lint-native-ui`, `lint-platform`, `lint-libraries` | pass; two drawing types fewer |
| `lint-deps`, `lint-swift-size` | already fail on `loom`; no new entries for `AvatarEditorUI` |

After the full compile, one line changed: `VideoAvatarCrop.rect` builds the same rectangle from a `CGPoint` and a `CGSize`. That line was compiled and tested on macOS with the portable part.

For the macOS compile, the packages that `AvatarEditorUI` depends on were built as interfaces only, from public Telegram-iOS sources.

**Still running:** a comparison of the old and new code on macOS with generated videos (playback range and looping, thumbnails, covers and export). I'll add the result here.

**Not checked:** the app was not built, so nobody opened the video avatar screen with this change. Worth a look: playing and trimming a clip, choosing a cover frame, and setting the avatar.
