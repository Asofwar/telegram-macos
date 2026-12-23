## Key change

Closes #2140, #2264 and #2265. The first half of #2140, saving received files, is in #2221 and #2271.

**Sending photos and files from the portable client** (`tools/portable-client`)
- The composer has a paper clip with Photo and File, and files can be dropped on the chat. They wait above the text field, where each can be removed, and are sent in order. The text becomes the caption of the first one, and a reply stays with it.
- JPEG, PNG and still WebP pictures go as photos of at most 1280 pixels per edge. `ImageDecodeHelper` makes the JPEG in the sandbox, turns it upright and leaves the metadata out, so the location of a photo isn't sent. The app never decodes the picture itself.
- A picture that can't become a photo (over 32 MB, damaged, or longer than 20:1) is never sent as the original without a word: the client asks first. Everything else, videos included, goes as a file.
- An upload shows its progress with a cross that cancels it. Cancelling, or deleting a message that wasn't sent, also deletes its copy from the disk.
- Files are copied to a private folder when they are attached, so a file that changes or disappears afterwards doesn't break the message. Copies left by an earlier run are removed at start.
- Empty, unreadable and too large files, groups that don't allow photos or files, long captions and several files in slow mode are refused with the app's own texts. While a message is edited, the waiting files are hidden and stay.

**Local time on Windows** (#2264)
- Times follow the clock of the computer, whatever language Windows is shown in. Foundation for Windows (Swift 6.2.3) looks the time zone up by its translated name, finds nothing when Windows isn't in English and falls back to GMT. `client_time_zone_prepare` now takes the untranslated key from `GetDynamicTimeZoneInformation` and turns it into an IANA name with the ICU library that comes with Swift. A zone ICU doesn't know becomes a fixed offset.
- Five zones always get the fixed offset (`Etc/UTC`, `Asia/Qyzylorda`, `America/Whitehorse`, `Europe/Volgograd`, `America/Mazatlan`), because setting one of them as `NSTimeZone.default` ends the app. None of them has daylight saving time today.
- `TZ` is set only while Foundation reads the name once at start. A `TZ` the user has set is left alone. Nothing changes on Linux and macOS.

**No leftover helpers on Windows** (`packages/PlatformIsolation`, #2265)
- A helper gets its job when it is created (`PROC_THREAD_ATTRIBUTE_JOB_LIST`), not after that. Until now an app that exited in between left a suspended `ImageDecodeHelper.exe` behind, and its folder couldn't be deleted.
- A normal exit waits until a running launch has deleted its AppContainer profile.

**Detached from AppKit** (`packages/DocumentXPC`)
- `DocumentImageImport.swift` no longer imports AppKit. Its bounded, cancellable import queue is generic over the image type and is given its bitmap decoder. The only caller, the favicon hook in `BrowserHooksInstall.swift`, used to get an `NSImage` and turn it into a `CGImage`. It now asks for the `CGImage` directly.

## Reason

The portable client could receive files but not send any. On Windows its chat times could be in UTC, and a client that was closed early could leave a process that blocked its own folder.

## Screenshot/video result (before/after)

Sample chats in a real X11 window on Linux, day and night.

### Before

![Before: the composer has only a text field](https://raw.githubusercontent.com/Asofwar/telegram-macos/0188e8c46651da717acc69bf48a5cf87ff4b426b/send-before.png)

### After

Attached, with a caption:

![After: a photo and a PDF wait above the text field](https://raw.githubusercontent.com/Asofwar/telegram-macos/0188e8c46651da717acc69bf48a5cf87ff4b426b/send-attached.png)

Sent. The sample has no server, so the uploads stay at 0%:

![After: both messages show an upload ring with a cross](https://raw.githubusercontent.com/Asofwar/telegram-macos/0188e8c46651da717acc69bf48a5cf87ff4b426b/send-uploading.png)

A 3000 × 100 picture, picked as a photo:

![After: the client asks before it attaches the original](https://raw.githubusercontent.com/Asofwar/telegram-macos/0188e8c46651da717acc69bf48a5cf87ff4b426b/send-question.png)

The Windows fixes have no pictures. Results with the packaged client on Windows 11 x64:

| | Before | After |
|---|---|---|
| Time zone in Foundation, on a Windows where the bug shows | GMT | the zone set in Windows, chat times match the clock |
| 10 starts, window closed 140 ms after it appeared | 6 left a suspended `ImageDecodeHelper.exe`, 6 left an AppContainer profile | nothing left |
| 40 starts with `--sample --shot --wait 3` | not measured | nothing left, all exit with 0 |

## Confirmation

**Tested on Linux x64 (Swift 6.2.3), with this branch on `loom` 3174723a, which includes #2305**
- Staged and built. `ClientUploadsTests` (15, new), `ClientDownloadsTests` (26), `ClientAppTests` (7) and `ClientDocumentTests` (1) pass without a server. The upload tests passed 60 runs in a row. `ImageDecodeIsolatedTests` (10) and the 9 unit tests of the media crate pass.
- The `--sample --shot` run ends with exit code 0 and draws the chat list, an open chat and the composer with the paper clip.
- In a real X11 window with sample chats, before the rebase onto #2305: attached with the file dialog, sent with a caption, cancelled a photo and a document and checked that their copies were gone from the disk, removed a file from the row, switched chats during an edit, and repeated an upload in a copy-protected chat. Also tried 48 and 108 megapixel photos, a 16384 × 2000 panorama, an empty file, an unreadable one and one over 2 GB. For these checks the client had the xdg portal file dialogs, which are not in this PR.
- `lint-deps`, `lint-platform`, `lint-native-ui`, `lint-libraries`, `lint-skin-coverage`, `lint-skin-branches` and `lint-screen-registrations` pass. `lint-portable` (its baseline doesn't add up) and `lint-swift-size` already fail on `loom` without this branch.

**Tested on Windows 11 x64 (Swift 6.2.3), before the rebase onto #2305**
- `stage.py` works and `--save` leaves `client.patch` unchanged. All 48 tests pass with none skipped (`ClientAppTests` 8, `ClientDownloadsTests` 25, `ClientUploadsTests` 15), and so do the 10 tests of `ImageDecodePortable`. `package.py --smoke` passes. The zip, unpacked in an empty folder, started 5 times with exit code 0 and left no process or AppContainer profile behind.
- In the packaged client (`--sample`), files were dropped on an open chat through OLE by a small test program, with the same data object that Explorer gives. A JPEG, a PDF and a text file dropped together show a thumbnail and two tiles with name and size. Sent with a caption, only the first message has it. The cross removes each message, and its local copy disappears.
- Read-only files and a file with a non-Latin name can be removed, or sent and cancelled. Nothing stays in the outgoing folder, and the originals keep their content and attributes. A 3000 × 100 JPEG asks before it is attached. The paper clip says to drop the files.
- The Windows fixes, on the same code before it was put on this branch: `IsolatedProcessTests` (9) pass, and so does the new `testTimesFollowTheSystemClock`. All 144 time zones of Windows were tried, one process for each: none ends the app, and 142 agree with Windows right now. Cuba and Morocco are an hour off, because the ICU data in Swift 6.2.3 is older than the rules in Windows.

**Tested on macOS 27.2 (Swift 6.4.2)**
- The `DocumentXPC` target compiles and all 4 tests in `DocumentImageImportTests` pass (72 assertions), one of them new. That Mac has no Xcode, so they ran through a small stand-in for XCTest. `DocumentFaviconPoisonTests.swift` compiles but was not run. A sample that creates the importer as `BrowserHooksInstall.swift` now does got a 40 × 40 `CGImage` from a 40 × 40 PNG. The hook itself was not compiled, because it is part of the app.

**Limits and what was not tested**
- No upload to Telegram's servers: everything ran on the sample database, without an account. The refusals for restricted groups and slow mode were not tried in a group either.
- Until a platform with file dialogs is installed (#2155), the paper clip says to drop the files on the chat. Dropping was tried on Windows only, and not with a real mouse from Explorer.
- When the client is closed with files that weren't sent, their copies stay until the next start.
- Not connected: albums, pasting a picture, sizes and thumbnails of videos, secret chats and replacing the media of a sent message.
- The media crate's `decode_fixtures` test fails here on `sample.webm`, because this build has no VP9. The PR doesn't touch that decoder.
- Since #2305, `stage.py --save` leaves the two sign-in pages out of `client.patch`, because it skips everything under `app/`. This PR keeps both sections and doesn't change `--save`.
- An AppContainer profile can still stay when the client crashes, is ended by force or Windows signs out. A time zone that changes while the client runs is noticed after a restart.
- The Mac app was not built, because it needs private sources. Windows ARM64 was not tested.

- [x] I confirm that I have tested the affected behavior and verified that it works properly, or verified the content and links for a documentation-only change.
