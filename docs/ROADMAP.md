# Roadmap

Priorities are based on everyday window-management workflows: keep the current
task intact, make related windows quick to reach, and spend less time arranging
the desktop.

## Priority 1: Recent-window switching

Add a quick way to return to the previously focused window without remembering
which direction it is in the scrolling layout. Explore a temporary MRU switcher
with useful scopes: current workspace, current monitor, all windows, and windows
from the current application. It must work while the focused column is
maximized or fullscreen. This takes inspiration from [Niri's recent-window
switcher](https://niri-wm.github.io/niri/Configuration:-Recent-Windows.html).

## Priority 2: Quick panels

Make named Hyprland special workspaces easy to use as quick panels. A special
workspace is a toggleable workspace that can be shown from any regular
workspace; it is not inherently one floating window. Put an app such as Obsidian,
TickTick, a terminal, or a music player there, then use window rules to make its
window floating and set a useful size and position. The app can stay running
while its panel is hidden. See [Hyprland's special-workspace
documentation](https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/).

Omaniri should make these panels easy to configure and summon without replacing
Hyprland's native special-workspace behavior.

## Priority 3: Workspace overview

Add a direct shortcut to open and close a Niri-style overview, with gesture
support in the gesture priority below. The first version should show the spatial
arrangement of workspaces and individual windows as selectable previews or
cards. Users should be able to focus a window and leave the overview without
searching through icons in the bar. See [Niri's overview
interaction](https://niri-wm.github.io/niri/Overview.html).

The longer-term direction is task-first navigation: use the overview to get
back on track, while common actions lead directly to a small set of work modes
such as editing video, coding, or writing notes. The overview should reduce
window-hunting, not become another large menu to browse.

## Priority 4: Configurable column proportions

Debug and refine the current `Super+Shift+R` adjacent-column resize cycle. Its
current ratios are equal, left-heavy, and right-heavy, but the result should be
predictable at either end of the scrolling layout and should resize the intended
pair every time.

Expose the ratio presets in the Omaniri popup: show a preview, let users enable
or disable presets, choose their order, and cycle through the enabled choices
with repeated presses. Start with `1/2:1/2`, `2/3:1/3`, and `1/3:2/3`; consider
custom proportions after the basic cycle is reliable.

## Priority 5: Gestures

Provide configurable touchpad gestures for the scrolling workflow:

- Three-finger horizontal swipe: focus the previous or next column on the
  current workspace.
- Three-finger vertical swipe: switch workspaces.
- Four-finger swipe up: open the overview of all workspaces.
- Four-finger swipe down: open the overview of the current workspace.

These should be easy to change or disable so they do not conflict with the
gestures Omarchy already assigns.

## Longer-term direction: Work modes

Reduce the number of window-management decisions during a task. Explore a small
set of direct work modes, for example `Edit`, `Code`, and `Notes`, that can
activate the relevant workspace and applications. Keep this simpler than a
general-purpose window catalogue; the goal is to get to work, not to manage a
larger set of windows.
