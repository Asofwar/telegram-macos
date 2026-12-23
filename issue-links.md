`TelegramLinks` is the portable link parser, so every platform that uses it gets the same result. It doesn't read several forms that https://core.telegram.org/api/links documents. I reproduced this with the package's tests on Linux.

**File:** `packages/TelegramLinks/Sources/TelegramLinks/LinkParsing.swift`

**Steps to reproduce**

1. Pass one of the links below to `parseInAppLink`.
2. Look at the action it returns.

| Link | Now | Expected |
| --- | --- | --- |
| `t.me/name/42?option=-_-_` | the poll option is dropped if its ID contains `-` or `_` | the poll option is read |
| `tg://bg?gradient=abcdef-123456&rotation=135` | nothing | the gradient |
| `tg://bg?color=abcdef` | a wallpaper named `abcdef` | the color |
| `tg:resolve?domain=name` | an unknown external link | the same as `tg://resolve?domain=name` |
| `tg://resolve?domain=name#top` | a user called `name#top` | the user `name` |
| `web.t.me`, `k.t.me` and other reserved addresses | a user called `web` or `k` | an ordinary web link |
| `www.t.me/name` | a user called `www` | the user `name` |

**Acceptance criteria**

- [ ] Every link in the table gives the expected action.
- [ ] Shared addresses (`msg_url`) and Passport requests keep their fragment.
- [ ] Usernames as subdomains, such as `name.t.me`, still open the user.
- [ ] Tests that don't need macOS cover each form.
