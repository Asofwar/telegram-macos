## Key change

Files and photos received in the portable client can now be downloaded and saved. Part of #2140 (the receiving half; sending from the composer is the second PR).

**In the chat** (`tools/portable-client`)
- Plain files get the same row as in the Mac app: icon, name, size, Download or Show Folder.
- A click downloads the file through Postbox and `MediaBox` with live progress, a second click stops it, and the finished file is copied to the download folder. A click on a finished file shows it in the file manager.
- Save As in the message menu works for files, photos, videos and audio. Copy-protected messages and chats, private chats included, and secret media offer neither, and protected private chats no longer offer Forward.
- A failed download, an unreadable local file and a failed write each show a notice in the window. A local file that is gone is downloaded again, and so is one whose cached part is removed while it downloads.
- File names from messages are cleaned before use: separators, control and bidi characters, Windows device names, leading dots, trailing dots and spaces, and length (255 UTF-8 bytes on Linux, 255 UTF-16 units and the path limit on Windows, extension kept, and a shortened name never gains a new one). An existing file is never overwritten in the download folder: identical content is reused, otherwise the copy gets a number. Save As replaces only a file that was there when the dialog was answered.
- The app only copies the received bytes. It never parses or opens them.
- The new `ClientDownloads` target holds this logic. It goes through `Platform.current.filePanels` and `Platform.current.workspace`, so it uses the native dialogs as soon as #2155 installs the providers. Until then Save As falls back to the download folder and Show Folder tells the path.
- `stage.py` reads the API credentials from `TELEGRAM_API_ID` and `TELEGRAM_API_HASH`, the variables the `ApiCredentials` package uses. It used to look for them in the source, where they no longer are, so staging a public checkout failed.

**Detached from AppKit** (`packages/`)
- `FeatureScreensUI/FilePanels/FilePanels.swift` no longer imports `Cocoa` or `LoomAppKit`. `savePanel(file:ext:for:)` takes a `PlatformWindow`. Lowering the window level while the panel is open moved behind a new panel host, `PlatformPanelHost.above(window:)`, in `PlatformMac`. The open request carries a `PlatformAppearance` instead of an AppKit appearance name.
- No caller of `savePanel` had to change: `FilePanelsHooksInstall.swift` and `MediaRenderHooksInstall.swift` pass their `Window` as before, and `BrowserHooksInstall.swift` uses the `named:` overload.
- `PlatformWorkspace.revealsFiles` says whether a platform can show a file in a file manager. It is false only for the headless one.

## Reason

A received document was only a bold name in the portable client: it could not be downloaded, saved or found on disk.

## Screenshot/video result (before/after)

The same chat with this PR's sample files, day and night. Before is the old window code: the old sample has no files.

### Before

![Before: files are only a bold name](https://raw.githubusercontent.com/Asofwar/telegram-macos/f4cad60773e43fbd9dd7aea835ceef3234a33bae/before.png)

### After

![After: file rows with Download and Show Folder](https://raw.githubusercontent.com/Asofwar/telegram-macos/f4cad60773e43fbd9dd7aea835ceef3234a33bae/after.png)

Progress, a failed download and the message menu:

![Progress, failure and menu](https://raw.githubusercontent.com/Asofwar/telegram-macos/f4cad60773e43fbd9dd7aea835ceef3234a33bae/states.png)

Save As, replacing a file, and Show Folder in a Linux desktop session:

![Save dialog, replace question and file manager](https://raw.githubusercontent.com/Asofwar/telegram-macos/f4cad60773e43fbd9dd7aea835ceef3234a33bae/linux-dialogs.png)

## Confirmation

**Tested on Linux (Swift 6.2.3)**
- Staged and built `ClientApp`; the `--sample` run renders in day and night. Clicked through download, stop, failure and the menu, and looked at photos, stickers, GIFs, voice, music and videos for regressions. In a sample private chat with copy protection turned on (a local change), the rows had no Download, a click did nothing and the menu had no Save As or Forward.
- `swift test --filter ClientDownloadsTests`: 26 tests pass without a server. They cover names for both systems, numbered copies, replacing a file, missing files, an unusable folder, and the download states (progress, stop, failure, retry, a removed cache).
- 27 file chooser and workspace tests of `PlatformLinuxTests` pass, including the new panel host.
- A desktop session (X11, xdg-desktop-portal-gtk, Nautilus, normal user): downloaded a file and saw it selected in the file manager, saved a file and a photo with the real Save dialog, replaced an existing file, cancelled. The portable client doesn't install a Linux provider yet (#2155), so I installed one locally for this check. That is not in this PR.
- `lint-portable --ci`, `lint-native-ui --ci`, `lint-platform`, `lint-libraries`, `lint-deps`, `lint-skin-coverage`, `lint-skin-branches` and `lint-screen-registrations` pass. `lint-swift-size` was already over its ceiling on `loom`; the new client code and its tests add to the total.

**Not tested**
- macOS: the Mac app was not built. On a hosted Mac (Xcode 26.2), `FilePanels.swift` compiles against `PlatformServices` and stubs of its other imports, and its two tests pass. `PlatformMac` didn't build there because that Xcode rejects `MacSystemServices.swift`, which this PR doesn't touch, for the 10.13 target. It reported no errors in the changed files, but `MacPlatformTests`, with its new check of the window level, did not run.
- Windows: the name and length rules are tested, but `ClientApp` was not built or run there.
- A real account: everything ran on the sample database. Save As was tried with a document and a photo, not with videos or audio.

**Known limits:** file rows have no thumbnails, files are never opened from the chat, Save As on a photo, video or audio that isn't cached yet shows no progress, new files are readable only by their owner, and saved files on Windows don't get the "downloaded from the internet" mark yet.

- [x] I confirm that I have tested the affected behavior and verified that it works properly, or verified the content and links for a documentation-only change.
