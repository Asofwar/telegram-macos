Closes #2661.

**Security: a risky file without a name opened with no warning.** The app warns before it opens a file such as an APK, SVG, 7z, RAR or DMG. If the file arrives without a name, the warning looks up its type in `Resources/data/mime-types.txt`, and these types weren't there. A sender could skip the warning by leaving the name out. Lockdown Mode decides by the same check (`needsPreviewWarning`), so its rule for risky files missed them too. Now all of them are recognized by their type.

A document can arrive without a file name; bots often send them that way. The app then takes the extension from the same table, and it had no entry for most current types.

**What else people saw**
- Save As and dragging out gave a nameless WebP, WebM, DOCX, JSON or M4A the name `….file`. Copying it to Downloads left it with no extension.
- Saving a file whose name has no extension from the music, picker and story menus passed on an empty extension and never looked at the type.

**What changed**
- The table gets 55 more extensions and 78 more types, including second names of formats it already knew (`video/x-matroska`, `application/gzip`, `audio/mp3`).
- `saveAs(_:account:)` treats an empty extension as missing, as the other `saveAs` already did.

**What stays the same**
- Every pair that was in the table before still gives the same answer in both directions.
- For the new extensions that macOS knows, the type we send is the one macOS 27.2.1 returned until now. Where macOS had no answer (`iso`, `deb`, `woff` and similar), the file is now sent with its real type instead of `application/octet-stream`.

**Tests**
- `MimeTypesTests` 6 of 6 and `LockdownFileActionsTests` 6 of 6 on macOS 27.2.1 (Xcode 27.3) with the real TelegramCore and Postbox. With the old table 5 of 6 pass in each: 29 types have no extension and none of the 10 risky types is recognized.
- The test for the types we send passes with both tables on macOS, so nothing changes there.
- TelegramTheme, TelegramThemeShare and TelegramMedia compile in full with 0 errors. The whole app wasn't built, and the menus weren't clicked through in a running app.
- `DocumentAttachmentPreviewTests` reads every image extension from this table. WebP, HEIC, HEIF, AVIF, JPEG XL, SVG, BMP and PSD pass one by one. DjVu lost its preview there, so I left it out of the table.
- The runs above were made with the DjVu line still in the table; removing it is the only change since, apart from a rebase without conflicts.
- `lint-portable`, `lint-native-ui`, `lint-libraries` and `lint-platform` pass.
