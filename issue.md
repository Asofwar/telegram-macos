A document can arrive without a file name; bots can send them that way. The app then takes the extension from `Resources/data/mime-types.txt`, which every platform shares. The table has no entry for WebP, HEIC, SVG, WebM, Matroska, FLAC, M4A, JSON, CSV, Office Open XML, 7z, RAR, APK and many other current types.

**Files:** `Resources/data/mime-types.txt`, `packages/TelegramMedia/Sources/MediaFetchPolicy/MediaFileSaving/FileSaveActions.swift`

**Steps to reproduce**

1. Receive a document without a file name whose type is, for example, `image/webp` or `application/vnd.android.package-archive`.
2. Save it, drag it out, copy it to Downloads, or open it.

| Action | Now | Expected |
| --- | --- | --- |
| Save As or drag out | the file is named `….file` | the extension of its type, such as `.webp` |
| Copy to Downloads | no extension | the extension of its type |
| Open a risky type (SVG, APK, 7z, RAR) | no warning, because the warning uses the same table | the warning for risky files |

Sending has the same gap: outside Apple platforms nothing fills in for a type that the table doesn't know.

**Acceptance criteria**

- [ ] Current types have their own extension in the table.
- [ ] Nameless risky files are recognized by their type.
- [ ] Every pair that is in the table today gives the same answer as before, in both directions.
- [ ] Tests cover the table and the warning.

I'm working on this. The fix is ready and its pull request follows right away.
