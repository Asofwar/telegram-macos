## Key change

The portable client can be staged, built and packaged directly on Windows x64 and ARM64, without a Mac, a Linux machine, WSL, `rsync` or `patch`. Closes #2153.

**Staging** (`tools/portable-client/stage.py`)
- `rsync`, `diff` and `patch` are replaced by Python (`files.py`) that gives the same result on every system. The checkout can have any `core.autocrlf` and `core.symlinks` setting: text is read with LF, links checked out as text files are followed, and paths may be longer than 260 characters.
- The API generator and Loom's `sync-fixtures.py` also get and give LF. With a CRLF scheme the generator wrote 2 of its 48 files and still exited with 0.
- Hunks of `client.patch` follow GNU patch's rules for shifted and changed context. `--save` keeps a recorded section byte for byte while it still gives the file in the tree.
- The four groups of generated sources that are not in Git (FlatSerialization, the Lean sync core and its two bindings) are copied from the submodule when they are there. Otherwise `generated.py` makes them with the pinned flatc and Lean, taken from `PATH` or downloaded from the official releases with a SHA-256 check.
- A public checkout can be staged. The script stopped there because `ApiCredentials` no longer holds an id and hash in this repository. It now falls back to `TELEGRAM_API_ID` and `TELEGRAM_API_HASH`, the variables `ApiCredentials` reads itself. An id and hash in the source still win.
- Missing tools, and paths that Swift for Windows can't use (accents, non-Latin letters), stop the script at once with a message.

**Packaging** (`tools/portable-client/package.py`)
- It detects the machine's processor, checks that Swift and Rust build for it, and reads the import tables of every program and library in the package. The Swift and Visual C++ DLLs that are needed are copied for that processor. A DLL that is missing, or built for another processor, is named together with what to install.
- The two C++ targets build with the current Visual Studio 2026. Its C++ library refuses the Clang of Swift 6.2.3 (`error STL1000`), so they get the define that `tools/test-linux-parsers` already uses for this.
- `--smoke` unpacks the finished package into a temporary folder, starts it with `--sample --shot` (on Windows with only the system folders on `PATH`) and fails when the screenshot is missing or blank.

**Detached from AppKit** (`packages/RichTextEditorViews`)
- `SyntaxHighlighting.swift` keeps the colors of highlighted code as `PlatformColor` and no longer imports `AppKit`. `CodeBlockBox.swift` turns them into `NSColor` where it hands them to the text layout. The hook in `ChatInputUIHooksInstall.swift` passes on the `PlatformColor` it already had.

New processes started by these Python scripts: `git archive`, `git ls-files` and `git diff --no-index` instead of `rsync`, `tar`, `diff` and `patch`; `flatc`, `lean` and telegram-ios's `lean_build.py` when sources have to be generated; `swift build --show-bin-path`, `swiftc -print-target-info`, `rustc -vV` and `vswhere` to find libraries; and the packaged client itself with `--smoke`. No Swift code starts a process.

## Reason

Until now the tree had to be staged on macOS or Linux and copied to Windows, and `package.py` copied the DLLs of whatever Swift came first on `PATH`.

## Screenshot/video result (before/after)

### Before

`stage.py` stopped on Windows because it called `rsync`, `diff` and `patch`.

### After

The packaged zip, unpacked in an empty folder and started with only the system folders on `PATH`:

![The sample chat list on Windows x64](https://raw.githubusercontent.com/Asofwar/telegram-macos/c606d680823a52024e261f4e3a62e76d0e6c7ad0/windows-x64.png)

## Confirmation

**Tested**

| Check | Windows x64 | Windows ARM64 | Linux x64 |
|---|---|---|---|
| `stage.py`, sources generated from scratch | yes | yes | yes |
| `stage.py --save` leaves `client.patch` unchanged | yes | yes | yes |
| Unit tests of the scripts | yes | yes | yes |
| `package.py` builds all three programs | yes | yes | yes |
| `package.py --smoke` | yes | still running | yes |

- Windows x64: Windows 11 with Swift 6.2.3, Visual Studio Build Tools 2026, `core.autocrlf=true`, Python 3.14 and 3.11. Before the last sync of `loom` also a clean `windows-latest` machine on GitHub with Visual Studio 2026 (MSVC 14.52).
- Windows ARM64: a clean `windows-11-arm` machine on GitHub. All three programs built, then the script stopped at an x64 `vcruntime140_1.dll` that Swift ships in its ARM64 runtime. It now leaves out DLLs for another processor. The DLLs it collects there start a small Swift program with only the system folders on `PATH`. The full run with `--smoke` takes about an hour and is still going; I'll add its result.
- Windows and Linux stage the same number of files, 3715. Compared byte by byte before the last sync of `loom`, all sources are identical. Two pictures of message bubbles, drawn by Loom's `sync-fixtures.py`, have the same pixels but other compressed bytes, because Python 3.14 for Windows uses zlib-ng.
- On Linux the new `package.py` gives the same package, file for file, as the old one from the same tree.
- The unit tests also pass on Python 3.10.11, the last 3.10 with a Windows installer.
- macOS 27.2 with Swift 6.4.2: `RichTextEditorViews` compiles with the changed `SyntaxHighlighting.swift` and `CodeBlockBox.swift`, and all 5 tests in `SyntaxHighlightTests` pass (32 assertions). That Mac has no Xcode, so they ran through a small stand-in for XCTest. The build used a `TelegramTheme` cut down to `ThemeInk`, because the public telegram-ios sources lack generated files, and a lowered availability line in `MacSystemServices.swift`. Neither edit is in this PR.

**Not tested**
- `stage.py` and `package.py` on macOS: I had no Mac with the whole toolchain. They take the same path there as on Linux, except that Lean and flatc have to be on `PATH` when sources are not prepared.
- The packaged client on Windows ARM64, until the run above ends.
- The one-line change in `ChatInputUIHooksInstall.swift`: it belongs to the full Mac app, which needs private sources.
- Signing in: everything ran with `--sample`.
- The public telegram-ios branch `loom-macos-pin` differs from the pinned commit in one function of `TimeBasedCleanup.swift`. For all runs I changed that function by hand so that the recorded patch applies. This is not part of the PR.

**Found on the way, not changed here:** the times in the client on Windows (#2264) and an image helper that can stay behind after a quick exit (#2265). Fixes for both follow in the next pull request.

- [x] I confirm that I have tested the affected behavior and verified that it works properly, or verified the content and links for a documentation-only change.
