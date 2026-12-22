# Agent notes for Omaniri

Omaniri adds Niri-style controls to Omarchy's built-in Hyprland scrolling
layout. These notes describe behavior that is easy to break when changing the
plugin. The README documents user-facing controls; `docs/ROADMAP.md` contains
planned work, which is not necessarily implemented.

## Source of truth and reload path

- Edit `hypr/omaniri.lua` in this repository. `bin/omaniri-toggle` copies it to
  `~/.local/state/omarchy/toggles/hypr/omaniri.lua`; that runtime copy is
  generated and must not be edited as the source.
- The toggle loader sources the copied file on Hyprland reload. The plugin does
  not own or replace Omarchy's main Hyprland config.
- `BarWidget.qml` is the bar widget and popup. Keep it aligned with the actual
  keybindings and options in the Lua source.
- The plugin uses Hyprland's in-process Lua API (`hl.*`) and Omarchy's labeled
  binding helper (`o.bind`). Prefer these APIs over spawning `hyprctl` or shell
  processes for window actions.

## Behavior to preserve

- `Super+H/J/K/L` uses the scrolling layout's own focus message on scrolling
  workspaces and falls back to directional focus on other layouts. Keep that
  fallback so users do not get `no such layoutmsg` errors.
- `Super+Shift+H/J/K/L` swaps windows. Hyprland rejects swaps involving
  fullscreen windows, so the handler temporarily clears and restores fullscreen
  state for tiled windows on the workspace. Do not remove this workaround or
  restore every window to a generic fullscreen state.
- `Super+Shift+R` resizes the focused column and its neighbor through a cycle of
  ratios. The final column pairs with its left neighbor. Its cycle state is
  associated with the workspace and the identities of both columns; preserve
  that relationship when changing the algorithm. See the roadmap: this feature
  still needs UX and edge-case work.
- `Super+C` is per-window center-follow. The first press saves the window's
  screen position and enables centering; the second press disables it and moves
  the scrolling viewport back to the saved position when the window is still on
  the same scrolling workspace.
- Center-follow temporarily changes global Hyprland settings. It saves and
  restores the user's values for `input.follow_mouse`,
  `scrolling.fullscreen_on_one_column`, and `scrolling.focus_fit_method`,
  including during Hyprland shutdown. Keep those restorations intact. In
  particular, the single-column setting prevents one centered window from
  expanding to the whole screen, and `focus_fit_method = 0` lets the leftmost
  column retain its centered camera offset.
- `Super+F` is fake-fullscreen/maximize so the window remains in the scrolling
  layout. `Super+Alt+F` requests the compositor fullscreen state. Preserve the
  distinction and test both when changing fullscreen behavior.
- `Super+Alt+L` calls Omarchy's workspace-layout toggle so its per-workspace
  layout choice persists. Do not replace it with a transient layout change.

## Editing and verification

- Keep `README.md` focused on implemented behavior. Put proposed features in
  `docs/ROADMAP.md` and label them as planned.
- For Lua or toggle changes, run `bash tests/smoke.sh` and `git diff --check`.
  The smoke test does not exercise a live compositor; changes to scrolling,
  centering, fullscreen, focus, or gestures may need manual testing in a Hyprland
  session.
- Avoid changing files in sibling repositories such as `omarchy_dotfiles` when
  working on Omaniri unless the task explicitly asks for a cross-repository
  change.
