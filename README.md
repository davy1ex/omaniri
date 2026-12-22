# Omaniri

Niri-style window management for Omarchy's **scrolling layout**.

![preview](preview.png)

Omaniri for the window-handling details below. It also works on a stock
Omarchy scrolling layout with no other plugin installed.

## What it adds

Bindings for the niri-style window handling, plus the layout default:

| Keys | Action |
| --- | --- |
| `SUPER + H / J / K / L` | focus left / down / up / right (layout-aware, so it also works while a column is maximized) |
| `SUPER + SHIFT + H / J / K / L` | move / swap the window — **works even in fake-fullscreen** |
| `SUPER + -` / `SUPER + =` | narrow / widen the focused column by 10% — **persists across focus changes**, and shrinks straight out of fake-fullscreen |
| `SUPER + SHIFT + R` | cycle the focused column and its right neighbor through `1/2:1/2`, `2/3:1/3`, and `1/3:2/3`; at the right edge, use the column to the left |
| `SUPER + Shift + =` | widen (the `+` key) |
| `SUPER + C` | center the focused column; press again to restore its previous position |
| `SUPER + F` | fake-fullscreen (maximized, stays in the layout) |
| `SUPER + Alt + F` | true fullscreen |
| `SUPER + Alt + L` | toggle the workspace between scrolling and dwindle |

It also sets the **scrolling layout as the default** for workspaces without an
explicit per-workspace rule, so a fresh install gets the niri-style layout
without touching any other file. `SUPER + Alt + L` still flips an individual
workspace back to dwindle and Omarchy remembers it.

When center-follow is enabled, Omaniri centers the focused column and the other
columns shift to either side. If that is the only column, Omaniri temporarily
disables `fullscreen_on_one_column` so a lone column keeps its configured
width. For the leftmost column, it temporarily sets `focus_fit_method` to `0`
so Hyprland keeps the negative camera offset needed to center it. Disabling
center-follow restores both previous settings and moves the viewport back to
the column's saved screen position. Hyprland exposes these options globally, so
other visible scrolling workspaces share the temporary settings.

Click the bar icon to open a **popup** with the on/off switch, this key list,
and a button to re-copy the config after an update. Right-click the icon flips
the config without opening the popup.

The two fixes that Omari and Omarchy do not have:

- **Move while fake-fullscreen.** Hyprland refuses with `Can't swap fullscreen
  window`. Omaniri briefly leaves fullscreen on every fullscreen window of
  the workspace, swaps, restores each window's exact state and refocuses — all
  synchronously in one frame, so nothing flickers.
- **Resize while fake-fullscreen, and make it stick.** A maximized window is
  re-applied to full width every time it regains focus, so a plain `colresize`
  is lost the moment you switch away and back. Omaniri leaves fake-fullscreen
  on shrink and starts from 90%, so the width survives.

On any non-scrolling workspace (dwindle/master) it falls back to the usual
`focus` / `resize` dispatchers, so it never raises "no such layoutmsg".

## Requirements

- Omarchy with the Quattro shell and the `omarchy plugin` commands.
- Hyprland with Lua configuration and the built-in **scrolling** layout.
- A Nerd Font for the bar glyph.
- No other dependency, no remote build, no privileged command, no network
  request. It runs inside the existing Omarchy shell with your permissions.

## Install

```sh
omarchy plugin add https://github.com/davy1ex/omaniri.git --enable
```

Then click the **Omaniri** glyph on the bar (or right-click it) to turn the
bindings on. It is off until you switch it on, so nothing is written to your
configuration without consent.

CLI equivalent:

```sh
bash ~/.config/omarchy/plugins/io.github.davy1ex.omaniri/bin/omaniri-toggle extras on
```

Verify with `bash tests/smoke.sh`.

## Remove

```sh
omarchy plugin remove io.github.davy1ex.omaniri --yes
```

or turn it off first so its Hyprland config is removed from the toggles
directory:

```sh
bash ~/.config/omarchy/plugins/io.github.davy1ex.omaniri/bin/omaniri-toggle extras off
```

## Test

Non-destructive: validates the manifest, compiles the Lua, checks the toggle,
and (when the plugin is on) asserts every promised binding is registered.

```sh
bash tests/smoke.sh
```

## How it works

Turning it on copies `hypr/omaniri.lua` into
`~/.local/state/omarchy/toggles/hypr/omaniri.lua`, the directory Omarchy's
default toggle loader (`default.hypr.toggles`) sources on every reload, then
runs `hyprctl reload`. Turning it off removes the file. No file under
`~/.config/hypr` is edited.

## Roadmap

See [the roadmap](docs/ROADMAP.md) for planned workflow improvements.

## Credits

Inspired by [Omari](https://github.com/chicreativetech/omari) (MIT) for the
layout-aware focus approach and the toggle-loader mechanism, and by the
[Niri](https://github.com/YaLTeR/niri) compositor for the interaction model.

## License

MIT — see [LICENSE](LICENSE).
