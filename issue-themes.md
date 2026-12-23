A theme that is exported or published loses its background unless the background is a picture. The rule is in the shared `ThemeWallpaper.paletteWallpaper` in `ThemeSettings`, which imports no Apple framework.

**File:** `packages/ThemeSettings/Sources/ThemeSettings/ThemeSettings.swift`

**Steps to reproduce**

1. Set a plain color, a gradient or a pattern with several colors as the background of a theme.
2. Export or publish the theme.
3. Look at the background written into the theme file.

| Background | Written now | Expected |
| --- | --- | --- |
| Plain color | `none` | the color |
| Gradient | `none` | a wallpaper link with all colors and the rotation |
| Pattern with several colors | only the first color, no rotation | all colors and the rotation |

A theme file whose background is a gradient link can't be chosen in the theme editor either, and the theme preview leaves the background out.

**Acceptance criteria**

- [ ] Color, gradient and pattern backgrounds are written in full.
- [ ] A gradient link in a theme file is read back in the theme editor and the preview.
- [ ] Picture backgrounds and the built-in one are written as before.
- [ ] Tests cover what is written for each kind.

I found this by reading the code and haven't followed the steps in the running app.
