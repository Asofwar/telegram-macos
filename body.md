Part of #1542. Related to #909.

## Key change

`QrStudioController.swift` no longer imports Cocoa. The logic behind QR Studio is now a portable target, `QrStudioModel`, in `packages/QrStudioUI`. It builds and is tested on Linux.

- **Moved as is:** colors and gradients, pan and drift, the pill's burn and particles, code animation, export layout and export motion. These files need only Foundation and, for geometry, `LoomGeometry`.
- **Taken out of the controller:** emoji lookup and the numbering of selected emoji, palette keys, pointer tilt, the throw after a drag, and the position of the card.
- **In the controller:** windows are `PlatformWindow`, pictures are `LoomPixelImage`, the pointer comes from `monitorLocal(mask:)` and `PlatformHost`, and the stage, code and pill layers go to Loom through `LoomLayerProvider`. This is how the file works without the import it still had after #1240.
- `QrStudioModelTests` is added to `tools/test-linux-parsers`. The change adds about 155 lines in all, half of them new tests; the package is on the allow list for portable code.

`QrStudioBackgroundStage.swift` and `QrStudioBackgroundContent.swift` are not touched. The shared scene for preview and export stays with #909.

## Reason

QR Studio kept its state logic in the same target as its AppKit views, so none of it could be built or tested off macOS.

## Screenshot/video result (before/after)

No visual change is intended, so there are no pictures. The pointer mask, coordinates and layer updates are the same calls as before, now behind the platform protocols.

## Confirmation

Linux (Swift 6.2.3) and macOS 27.2.1 on Apple silicon (Xcode 27.3):

| Check | Result |
| --- | --- |
| `QrStudioModelTests` on Linux | 47 tests, 0 failures |
| `QrStudioModelTests` on macOS | 47 tests, 0 failures |
| Full compile of `QrStudioModel` and `QrStudioUI` on macOS | 0 errors |
| Compile of `QrStudioUITests` and of stand-ins for the app target's three QR Studio handlers | 0 errors |
| `lint-portable`, `lint-native-ui`, `lint-platform` | pass |
| `lint-deps`, `lint-swift-size` | already fail on `loom`; no new entries for QR Studio |

For the macOS compile, the packages that `QrStudioUI` depends on were built as interfaces only, from the public `loom-macos-pin` sources.

Not checked:

- The app was not built, so nobody opened the QR Studio screen with this change. Worth a look: the tilt when the pointer moves over the window, a drag and release, emoji selection, and share and save.
- `QrStudioUITests` were compiled but not run, because they need native libraries that are not public.

- [x] I tested the moved logic on Linux and macOS and compiled the screen on macOS. The screen itself was not run, see above.
