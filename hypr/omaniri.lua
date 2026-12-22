-- Omaniri -- Niri-style window management for Hyprland's scrolling layout.
--
-- This file is NOT loaded from ~/.config/hypr directly. The plugin's
-- bin/omaniri-toggle copies it into
-- ~/.local/state/omarchy/toggles/hypr/omaniri.lua, a directory Omarchy's
-- toggle loader (default.hypr.toggles, required from hyprland.lua) sources on
-- every reload. Turning the plugin off removes it again.
--
-- It replaces Omarchy's default bindings for the keys it uses, so it works on a
-- stock Omarchy scrolling layout and next to the Omari plugin alike. Keys whose
-- physical position matters are bound by keycode (code:20/21) so they work
-- under non-US layouts too.

-- ------------------------------------------------------------- the mode ---
-- Make the scrolling (niri-like) layout the default for workspaces that have no
-- explicit per-workspace rule. A workspace switched back to dwindle with
-- SUPER+ALT+L keeps its own saved rule, so the toggle below still works.
hl.config({ general = { layout = "scrolling" } })

-- ------------------------------------------------------------------ focus ---
-- On the scrolling layout movefocus no-ops while the focused column is
-- maximized/fullscreen, so use the layout's own focus message there and fall
-- back to movefocus on other layouts (dwindle/master).
local function focus_in(direction)
  return function()
    local window = hl.get_active_window()
    local workspace = (window and window.workspace) or hl.get_active_workspace()

    if workspace and workspace.tiled_layout == "scrolling" then
      hl.dispatch(hl.dsp.layout("focus " .. direction))
    else
      hl.dispatch(hl.dsp.focus({ direction = direction }))
    end
  end
end

hl.unbind("SUPER + H")
hl.unbind("SUPER + J")
hl.unbind("SUPER + K")
hl.unbind("SUPER + L")
o.bind("SUPER + H", "Focus left",  focus_in("l"))
o.bind("SUPER + J", "Focus down",  focus_in("d"))
o.bind("SUPER + K", "Focus up",    focus_in("u"))
o.bind("SUPER + L", "Focus right", focus_in("r"))

-- ----------------------------------------------------------- move / swap ---
-- Hyprland refuses to swap a window that is fullscreen or maximized ("Can't
-- swap fullscreen window"). Leave fullscreen on every fullscreen tiled window
-- on the workspace for the duration of the swap, then restore each window's
-- exact state. Everything runs synchronously in one handler, so the
-- intermediate frame is never drawn and there is no flicker.
local function swap_window(direction)
  local active = hl.get_active_window()
  if not active then
    return
  end

  local restore = {}

  for _, window in ipairs(hl.get_windows({ workspace = active.workspace })) do
    if not window.floating and (window.fullscreen ~= 0 or window.fullscreen_client ~= 0) then
      restore[#restore + 1] = { window = window, internal = window.fullscreen, client = window.fullscreen_client }
      hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = window }))
    end
  end

  hl.dispatch(hl.dsp.window.swap({ direction = direction }))

  for _, state in ipairs(restore) do
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = state.internal, client = state.client, window = state.window }))
  end

  hl.dispatch(hl.dsp.focus({ window = active }))
end

hl.unbind("SUPER + SHIFT + H")
hl.unbind("SUPER + SHIFT + J")
hl.unbind("SUPER + SHIFT + K")
hl.unbind("SUPER + SHIFT + L")
o.bind("SUPER + SHIFT + H", "Move window left",  function() swap_window("l") end)
o.bind("SUPER + SHIFT + J", "Move window down",  function() swap_window("d") end)
o.bind("SUPER + SHIFT + K", "Move window up",    function() swap_window("u") end)
o.bind("SUPER + SHIFT + L", "Move window right", function() swap_window("r") end)

-- --------------------------------------------------------- column width ---
-- colresize changes the focused column's width in steps of 10% on the scrolling
-- layout. While a window is flagged fullscreen/maximized, Hyprland re-applies
-- full width every time the window regains focus, so the width would not stick:
-- leave fake-fullscreen on shrink and start from 90%. Growing a fullscreen
-- window has nothing to add, so it is a no-op.
local function resize_window_width(grow)
  local active = hl.get_active_window()
  if not active then
    return
  end

  local layout = active.workspace and active.workspace.tiled_layout
  local fullscreen = active.fullscreen ~= 0 or active.fullscreen_client ~= 0

  if layout == "scrolling" then
    if fullscreen then
      if not grow then
        hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = active }))
        hl.dispatch(hl.dsp.layout("colresize 0.9"))
      end
      return
    end

    hl.dispatch(hl.dsp.layout("colresize " .. (grow and "+0.1" or "-0.1")))
    return
  end

  -- Fallback for dwindle/master. A fullscreen window refuses resize, so leave
  -- fullscreen first; don't re-maximize, or the resize would be undone.
  if fullscreen then
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = active }))
  end

  hl.dispatch(hl.dsp.window.resize({ x = (grow and -100 or 100), y = 0, relative = true }))
end

-- Omarchy's defaults on these keycodes were "Expand/Shrink window left" and
-- "Expand window down"; the scrolling layout is where widths matter.
hl.unbind("SUPER + code:20")
hl.unbind("SUPER + code:21")
hl.unbind("SUPER + SHIFT + code:21")
o.bind("SUPER + code:20", "Narrow column", function() resize_window_width(false) end)
o.bind("SUPER + code:21", "Widen column",  function() resize_window_width(true) end)
o.bind("SUPER + SHIFT + code:21", "Widen column", function() resize_window_width(true) end)

-- ------------------------------------------------------- auto-size pair ---
-- Cycle the focused scrolling column together with its immediate neighbor:
-- equal, left-heavy, right-heavy. At the end of the tape, pair the focused
-- (rightmost) column with the one immediately to its left.
local auto_size_cycle = {}
local auto_size_ratios = {
  { left = 0.5,   right = 0.5   },
  { left = 0.667, right = 0.333 },
  { left = 0.333, right = 0.667 },
}

local function scrolling_columns(workspace)
  local by_index = {}

  for _, window in ipairs(hl.get_windows({ workspace = workspace })) do
    local layout = window.layout
    local column = layout and layout.name == "scrolling" and layout.column
    if column and type(column.index) == "number" then
      local group = by_index[column.index]
      if not group then
        group = {
          index = column.index,
          width = column.width,
          window = window,
          windows = column.windows or { window },
        }
        by_index[column.index] = group
      end

      if window.active then
        group.window = window
      end
    end
  end

  local columns = {}
  for _, column in pairs(by_index) do
    columns[#columns + 1] = column
  end
  table.sort(columns, function(left, right) return left.index < right.index end)
  return columns
end

local function column_identity(column)
  local addresses = {}
  for _, window in ipairs(column.windows or {}) do
    addresses[#addresses + 1] = window.address
  end
  if #addresses == 0 and column.window then
    addresses[1] = column.window.address
  end
  table.sort(addresses)
  return table.concat(addresses, ",")
end

local function matches_auto_size_state(left, right, state)
  local expected = auto_size_ratios[state]
  return left.width and right.width
    and math.abs(left.width - expected.left) < 0.04
    and math.abs(right.width - expected.right) < 0.04
end

local function leave_fullscreen(column)
  local windows = column.windows
  if not windows or #windows == 0 then
    windows = { column.window }
  end

  for _, window in ipairs(windows) do
    if window and (window.fullscreen ~= 0 or window.fullscreen_client ~= 0) then
      hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = window }))
    end
  end
end

local function set_column_width(column, width)
  local target = column.window or (column.windows and column.windows[1])
  if not target then
    return false
  end

  hl.dispatch(hl.dsp.focus({ window = target }))
  hl.dispatch(hl.dsp.layout("colresize " .. tostring(width)))
  return true
end

local function auto_size_adjacent_columns()
  local active = hl.get_active_window()
  local workspace = active and active.workspace
  local active_layout = active and active.layout
  local active_column = active_layout and active_layout.name == "scrolling" and active_layout.column
  if not active or not workspace or workspace.tiled_layout ~= "scrolling" or not active_column then
    return
  end

  local columns = scrolling_columns(workspace)
  if #columns < 2 then
    return
  end

  local active_position
  for i, column in ipairs(columns) do
    if column.index == active_column.index then
      active_position = i
      break
    end
  end
  if not active_position then
    return
  end

  local left, right
  if active_position < #columns then
    left, right = columns[active_position], columns[active_position + 1]
  else
    left, right = columns[active_position - 1], columns[active_position]
  end

  local key = table.concat({ tostring(workspace.id), column_identity(left), column_identity(right) }, ":")
  local previous = auto_size_cycle[key]
  if previous and not matches_auto_size_state(left, right, previous) then
    previous = nil
  end
  local next_state = ((previous or 0) % #auto_size_ratios) + 1
  local ratio = auto_size_ratios[next_state]

  leave_fullscreen(left)
  leave_fullscreen(right)
  set_column_width(left, ratio.left)
  set_column_width(right, ratio.right)
  hl.dispatch(hl.dsp.focus({ window = active }))

  auto_size_cycle[key] = next_state
end

hl.unbind("SUPER + SHIFT + R")
o.bind("SUPER + SHIFT + R", "Auto-size adjacent columns", auto_size_adjacent_columns)

-- --------------------------------------------------------------- center ---
-- Niri's Mod+C. Only the scrolling layout has a center concept, so stay silent
-- elsewhere instead of raising "no such layoutmsg".
local centered_windows = {}
local centered_restore_positions = {}
local original_follow_mouse = nil
local original_fullscreen_on_one_column = nil
local original_focus_fit_method = nil

local function has_centered_windows()
  for _, centered in pairs(centered_windows) do
    if centered then
      return true
    end
  end
  return false
end

local function restore_follow_mouse_if_idle()
  if has_centered_windows() then
    return
  end

  if original_follow_mouse ~= nil then
    hl.config({ input = { follow_mouse = original_follow_mouse } })
    original_follow_mouse = nil
  end
end

-- Keep a centered single column at its configured width. Hyprland normally
-- expands the only column to the full monitor, so disable that behavior only
-- while center-follow is active for the lone column.
--
-- The first column needs one more adjustment: centerStrip() sets a negative
-- camera offset so the column can sit in the middle, but the scrolling layout
-- resets negative offsets unless focus_fit_method is 0. Temporarily enable
-- that method for the centered left edge and restore the user's setting after.
local function sync_centering_config(active)
  local workspace = active and active.workspace
  local column = active and active.layout and active.layout.column
  local columns = workspace and workspace.tiled_layout == "scrolling" and scrolling_columns(workspace) or {}
  local is_centered = active and active.address and centered_windows[active.address]
    and workspace and workspace.tiled_layout == "scrolling"
  local is_single_column = #columns == 1
    or (#columns == 0 and workspace and workspace.windows == 1 and not active.floating)
  local should_center_single = is_centered and is_single_column
  local should_center_left_edge = is_centered and column and #columns > 1
    and columns[1].index == column.index

  if should_center_single then
    if original_fullscreen_on_one_column == nil then
      original_fullscreen_on_one_column = hl.get_config("scrolling.fullscreen_on_one_column")
      if original_fullscreen_on_one_column == nil then
        original_fullscreen_on_one_column = true
      end
    end

    if original_fullscreen_on_one_column then
      hl.config({ scrolling = { fullscreen_on_one_column = false } })
      hl.exec_scheduled_prop_refresh_immediately()
    end
  elseif original_fullscreen_on_one_column ~= nil then
    hl.config({ scrolling = { fullscreen_on_one_column = original_fullscreen_on_one_column } })
    hl.exec_scheduled_prop_refresh_immediately()
    original_fullscreen_on_one_column = nil
  end

  if should_center_left_edge then
    if original_focus_fit_method == nil then
      original_focus_fit_method = hl.get_config("scrolling.focus_fit_method")
      if original_focus_fit_method == nil then
        original_focus_fit_method = 1
      end
    end

    if original_focus_fit_method ~= 0 then
      hl.config({ scrolling = { focus_fit_method = 0 } })
      hl.exec_scheduled_prop_refresh_immediately()
    end
  elseif original_focus_fit_method ~= nil then
    hl.config({ scrolling = { focus_fit_method = original_focus_fit_method } })
    hl.exec_scheduled_prop_refresh_immediately()
    original_focus_fit_method = nil
  end
end

local function sync_centering_config_soon()
  hl.timer(function()
    sync_centering_config(hl.get_active_window())
  end, { timeout = 1, type = "oneshot" })
end

hl.on("hyprland.shutdown", function()
  if original_follow_mouse ~= nil then
    hl.config({ input = { follow_mouse = original_follow_mouse } })
    original_follow_mouse = nil
  end
  if original_fullscreen_on_one_column ~= nil then
    hl.config({ scrolling = { fullscreen_on_one_column = original_fullscreen_on_one_column } })
    original_fullscreen_on_one_column = nil
  end
  if original_focus_fit_method ~= nil then
    hl.config({ scrolling = { focus_fit_method = original_focus_fit_method } })
    original_focus_fit_method = nil
  end
end)

local function set_centered_window(window_address, centered)
  if centered then
    if not has_centered_windows() then
      original_follow_mouse = hl.get_config("input.follow_mouse")
      if original_follow_mouse ~= nil then
        hl.config({ input = { follow_mouse = 0 } })
      end
    end
    centered_windows[window_address] = true
  else
    centered_windows[window_address] = nil
    restore_follow_mouse_if_idle()
    sync_centering_config(hl.get_active_window())
  end
end

local function capture_center_position(window)
  local at = window and window.at
  if not at then
    return nil
  end

  local direction = hl.get_config("scrolling.direction") or "right"
  local vertical = direction == "up" or direction == "down"
  local position = vertical and at.y or at.x
  if type(position) ~= "number" then
    return nil
  end

  return {
    position = position,
    vertical = vertical,
    reversed = direction == "left" or direction == "up",
    workspace = window.workspace and window.workspace.name,
  }
end

local function restore_center_position(window, saved)
  if not window or not saved or not window.workspace or window.workspace.tiled_layout ~= "scrolling"
    or (saved.workspace and saved.workspace ~= window.workspace.name) then
    return
  end

  local at = window.at
  if not at then
    return
  end
  local position = saved.vertical and at.y or at.x
  if type(position) ~= "number" then
    return
  end

  local delta = saved.position - position
  if saved.reversed then
    delta = -delta
  end
  if math.abs(delta) < 0.5 then
    return
  end

  -- Scrolling's pixel move changes the camera offset; use the focused window's
  -- screen position to undo exactly the shift caused by center().
  hl.dispatch(hl.dsp.layout("move " .. tostring(delta)))
  hl.dispatch(hl.dsp.focus({ window = window }))
end

local function center_window(window_address)
  if window_address == nil then
    return
  end

  hl.timer(function()
    if not centered_windows[window_address] then
      return
    end

    local active = hl.get_active_window()
    local workspace = active and active.workspace
    if active and active.address == window_address and workspace and workspace.tiled_layout == "scrolling" then
      sync_centering_config(active)
      hl.dispatch(hl.dsp.layout("center"))
    end
  end, { timeout = 1, type = "oneshot" })
end

-- Center-follow belongs to the window toggled with Super+C. Re-focusing that
-- window by click or key centers it again; other windows do not inherit the mode.
local FOCUS_REASON_FFM = 1 -- Hyprland focus-follow-mouse.
hl.on("window.active", function(window, focus_reason)
  sync_centering_config(hl.get_active_window())

  if focus_reason == FOCUS_REASON_FFM then
    return
  end

  local workspace = window and window.workspace
  local window_address = window and window.address
  if window_address ~= nil and centered_windows[window_address] and workspace and workspace.tiled_layout == "scrolling" then
    center_window(window_address)
  end
end)

hl.on("window.destroy", function(window)
  local window_address = window and window.address
  if window_address ~= nil and centered_windows[window_address] then
    set_centered_window(window_address, false)
    centered_restore_positions[window_address] = nil
  end
  sync_centering_config_soon()
end)

hl.on("window.open", sync_centering_config_soon)
hl.on("window.move_to_workspace", sync_centering_config_soon)

local function restore_after_bar_panel(layer)
  if not layer or layer.namespace ~= "omarchy-keyboard-panel" then
    return
  end

  local active = hl.get_active_window()
  local window_address = active and active.address
  local workspace = active and active.workspace
  if window_address ~= nil and centered_windows[window_address] and workspace and workspace.tiled_layout == "scrolling" then
    center_window(window_address)
  end
end

hl.on("layer.opened", restore_after_bar_panel)
hl.on("layer.closed", restore_after_bar_panel)

hl.unbind("SUPER + C")
o.bind("SUPER + C", "Toggle center-follow for this window", function()
  local window = hl.get_active_window()
  local workspace = window and window.workspace
  local window_address = window and window.address

  if window_address ~= nil then
    if centered_windows[window_address] then
      local saved_position = centered_restore_positions[window_address]
      set_centered_window(window_address, false)
      centered_restore_positions[window_address] = nil
      restore_center_position(hl.get_active_window(), saved_position)
    elseif workspace and workspace.tiled_layout == "scrolling" then
      centered_restore_positions[window_address] = capture_center_position(window)
      set_centered_window(window_address, true)
      sync_centering_config(window)
      hl.dispatch(hl.dsp.layout("center"))
    end
  end
end)

-- ---------------------------------------------------------- fullscreen ---
-- Mod+F is fake-fullscreen: the window stays in the tiling layout (its column
-- keeps its width and position), so move/resize below keep working on it.
-- Mod+Alt+F is the real compositor fullscreen (the app does not learn it is
-- fullscreen), the look you get from a video player's own fullscreen button.
hl.unbind("SUPER + F")
o.bind("SUPER + F", "Fake fullscreen", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.unbind("SUPER + ALT + F")
o.bind("SUPER + ALT + F", "Full screen", hl.dsp.window.fullscreen_state({ internal = 2, client = 1 }))

-- ------------------------------------------------------- layout toggle ---
-- Flip the focused workspace between scrolling and dwindle. Omarchy owns the
-- per-workspace rule and remembers it across reloads.
hl.unbind("SUPER + ALT + L")
o.bind("SUPER + ALT + L", "Toggle scrolling/dwindle layout", "omarchy-hyprland-workspace-layout-toggle")
