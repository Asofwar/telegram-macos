Part of #1542. Telegram links that the app could not read, and themes that lost their background.

**Links** (checked against https://core.telegram.org/api/links)

| Link | Before | Now |
|---|---|---|
| `t.me/name/42?option=-_-_` | the poll option is ignored whenever its ID contains `-` or `_` | the option is highlighted |
| `tg://bg?gradient=abcdef-123456&rotation=135` | nothing happens | the gradient opens |
| `tg://bg?color=abcdef` | "wallpaper doesn't exist", because the color was looked up as a name | the color opens |
| `tg:resolve?domain=name` | handled as an unknown external link | opens in the app |
| `tg://resolve?domain=name#top` | looks for a user called `name#top` | opens `name` |
| `web.t.me`, `k.t.me` and other reserved addresses | open a user called `web` or `k` | stay ordinary web links |
| `www.t.me/name` | opens a user called `www` | opens `name` |

A test expected `tg://user?id=42#top` to do nothing. The documentation says that the fragment is always ignored, so the test now expects the user. Shared addresses (`msg_url`) and Passport requests keep their fragment.

**Themes.** Exporting or publishing a theme wrote `none` for a plain color or gradient background, and only the first color of a pattern, without its rotation. The theme now keeps all of them, as wallpaper links. Choosing a theme file in the theme editor failed when its background was a gradient link, and the theme preview left it out; both now read it.

**Portable code.** Cached wallpapers are written through `Platform.current`, with the same formats and quality as before, so `WallpaperCache.swift` no longer imports ImageIO.

**Checks**
- macOS: TelegramLinks, ThemeSettings, SettingsUI and TelegramMedia compile in full, 0 errors, no warnings in the changed files.
- macOS, with the real TelegramCore and Postbox: 68 of 69 TelegramLinks tests pass. The other one, about proxy links, stopped on a class that my test setup replaced with a stand-in; I am repeating it with the real class. The new link tests fail on the old code.
- `lint-portable`, `lint-native-ui`, `lint-libraries` and `lint-platform` pass.
- Still running on macOS: the ThemeSettings tests and a comparison of the wallpaper JPEG before and after. I will add the results here.
- Not done: the whole app was not built or opened. The one changed file in the app target, `SettingsHooksInstall.swift`, was only checked for syntax.
