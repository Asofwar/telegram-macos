## Key change

Follow-up to #2221, which landed on `beta` as 910ade32 before its last two commits. Part of #2140.

**Saving received files in the portable client** (`tools/portable-client`)
- Private chats with copy protection no longer offer Download, Save As or Forward. The setting is stored in the user's cached data, not in the message, so `message.isCopyProtected()` alone missed it. The rows and the menu also update when the setting changes while the chat is open.
- A download whose cached part is removed starts again. `MediaBox` drops a running fetch without a word when its file is removed, for example because the message was deleted elsewhere. The row then kept its progress, and Save As never finished or failed.
- Save As replaces only a file that was there when the dialog was answered. A file that appears during the download is kept and the save fails with a notice. Replacing a file keeps its permissions and follows a symbolic link to the real file.
- A shortened name never gains a new extension (`Invoice ….exe   scan.pdf copy` can't end in `.exe`). Windows device names and leading dots followed by a combining mark are caught too.
- The download tests no longer fail now and then. They removed their folder while the cache database was still opening, which crashed about one run in twenty, and read a copy before it was fully written.

**Detached from CoreGraphics** (`packages/WidgetRenderXPC`)
- `WidgetSurfaceAllocation.swift` no longer imports CoreGraphics. Its color space helper, `WidgetSurfaceColor`, moved unchanged next to its AppKit code in `RemoteWidgetView.swift`, in the same module.

## Reason

In the current `loom`, a file from a private chat whose owner turned on copy protection can be downloaded, saved and forwarded.

## Screenshot/video result (before/after)

The message menu of a file in a sample private chat with copy protection turned on (a local change to the sample data, not in this PR).

### Before

![Before: Download, Save As and Forward are offered](https://raw.githubusercontent.com/Asofwar/telegram-macos/136e3c0338388267a027fdc0e2d1d0a4a95bb66d/protected-before.png)

### After

![After: none of them is offered](https://raw.githubusercontent.com/Asofwar/telegram-macos/136e3c0338388267a027fdc0e2d1d0a4a95bb66d/protected-after.png)

## Confirmation

**Tested on Linux (Swift 6.2.3), with this branch on `loom` 653a97b9**
- Staged and built `ClientApp` from scratch. In the sample run with a protected private chat, the file rows have no Download or Show Folder and the menu has no Save As or Forward (screenshots above). Without the protection all of them are there.
- In a real X11 window: opened chats with photos, stickers and videos, downloaded a file, saved another with Save As. Both arrived in the download folder.
- `ClientDownloadsTests` (26) and `ClientAppTests` (7) pass without a server. The download suite then passed 200 runs in a row.
- `lint-portable --ci`, `lint-native-ui --ci`, `lint-platform`, `lint-libraries`, `lint-deps`, `lint-skin-coverage` and `lint-skin-branches` pass. `lint-swift-size` is over its ceiling on `loom` already; this PR adds to `tools/portable-client`.

**Compiled on macOS 27.2 (Swift 6.4.2)**
- The `WidgetRenderXPC` target compiles, both changed files included. For that build twidget used its `gumbo` parser and `NovaEngineFFI` was an empty placeholder, because their prebuilt binaries aren't in git. The package's tests were not run and no widget was opened.

**Not tested**
- The Mac app was not built, because it needs private sources.
- Windows: the name rules are tested, but `ClientApp` was not built or run there.
- A real account: everything ran on the sample database.

- [x] I confirm that I have tested the affected behavior and verified that it works properly, or verified the content and links for a documentation-only change.
