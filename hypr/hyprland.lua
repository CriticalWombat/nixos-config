-- Luke's Hyprland config: a scrolling, trackpad-first laptop setup.
--
-- Mental model
--   * Windows sit side by side on a horizontal tape.   3 fingers left/right
--   * Workspaces are stacked vertically.               3 fingers up/down
--   * Overview / drop-down terminal.                   4 fingers up/down
--   Keyboard: SUPER + arrows moves around, adding SHIFT carries the window.
--
-- SUPER + H lists every bind, read live from the descriptions in this file.
-- This file is live (~/.config/hypr is a symlink to the repo): saving reloads.
-- Check it first with:  Hyprland --verify-config -c hypr/hyprland.lua
-- Docs: https://wiki.hypr.land/   API stubs: <hyprland>/share/hypr/stubs/

local home    = os.getenv("HOME")
local repo    = home .. "/nixos-config"
local scripts = repo .. "/hypr/scripts"
local rofi    = "rofi -theme " .. repo .. "/rofi/config.rasi"

local terminal    = "kitty"
local fileManager = "dolphin"
local browser     = "firefox"

local mod = "SUPER"

-- Catppuccin Mocha
local mauve, pink, surface1, crust = "cba6f7", "f5c2e7", "45475a", "11111b"


------------------
---- MONITORS ----
------------------

-- 1920x1080 at 1.2 is exactly 1600x900 logical, so no fractional blur.
-- disabled = false matters: without it, re-applying this rule after the lid
-- code below has turned the panel off would leave it off.
local laptopPanel = { output = "eDP-1", mode = "preferred", position = "auto", scale = 1.2, disabled = false }

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.monitor(laptopPanel)


---------------------
---- ENVIRONMENT ----
---------------------

-- Matches home.pointerCursor.size in modules/home/gtk-qt.nix.
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Qt apps follow the GTK theme. Only here, never session-wide: it crashes Plasma.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
-- Hyprland also exports it to the systemd user manager, which outlives a quick
-- log out. Clear it on exit so logging straight into Plasma works.
hl.on("hyprland.shutdown", function()
    os.execute("systemctl --user unset-environment QT_QPA_PLATFORMTHEME")
end)


-------------------
---- AUTOSTART ----
-------------------

-- waybar, swaync, hypridle, swaybg and the polkit agent are systemd user
-- services (modules/home/session.nix), so they restart on failure and are
-- not listed here.
hl.on("hyprland.start", function()
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("wl-paste --watch cliphist store")
    -- Pre-spawn the drop-down terminal, hidden, so toggling it is instant.
    hl.exec_cmd("kitty --class scratchterm", { workspace = "special:scratchterm silent" })
    -- A top-level hl.plugin.load() silently no-ops on reload; this doesn't.
    hl.exec_cmd("hyprctl plugin load " .. home .. "/.config/hypr/plugins/hyprspace.so")
end)


-----------------
---- PLUGINS ----
-----------------

-- Loading a plugin re-runs this file, so the options are applied then.
-- Without the guard they are "unknown config key" errors until it loads.
if hl.plugin.overview then
    hl.config({
        plugin = {
            overview = {
                panelHeight          = 180,
                hideTopLayers        = false,
                hideBackgroundLayers = false,
                drawActiveWorkspace  = true,
                centerAligned        = true,
                exitOnClick          = true,
                switchOnDrop         = true,
                exitOnSwitch         = false, -- keep open to move several windows
            },
        },
    })
end

local function toggleOverview()
    if hl.plugin.overview then
        hl.plugin.overview.toggle()
    else
        hl.exec_cmd(rofi .. " -show window") -- plugin missing: still get a switcher
    end
end


-- Opening a special workspace only focuses its window if the pointer happens
-- to be over it. Focus it explicitly so you can type straight away.
local function toggleSpecial(name, respawn)
    return function()
        hl.dispatch(hl.dsp.workspace.toggle_special(name))
        local ws = hl.get_active_special_workspace()
        if not ws then return end
        local latest
        for _, w in ipairs(hl.get_workspace_windows(ws)) do
            if not latest or w.focus_history_id < latest.focus_history_id then latest = w end
        end
        if latest then
            hl.dispatch(hl.dsp.focus({ window = latest }))
        elseif respawn then
            hl.exec_cmd(respawn)
        end
    end
end

local dropdown = "kitty --class scratchterm"
local toggleTerminal = toggleSpecial("scratchterm", dropdown)


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        layout      = "scrolling",
        gaps_in     = 4,
        gaps_out    = 8,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(" .. mauve .. "ff)", "rgba(" .. pink .. "ff)" }, angle = 45 },
            inactive_border = "rgba(" .. surface1 .. "80)",
        },
        resize_on_border = true, -- grab any window edge, no modifier needed
        allow_tearing    = false,
    },

    decoration = {
        rounding         = 10,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled      = true,
            range        = 12,
            render_power = 3,
            color        = "rgba(" .. crust .. "80)",
        },
        blur = {
            enabled  = true,
            size     = 6,
            passes   = 2,
            vibrancy = 0.17,
        },
    },

    scrolling = {
        column_width             = 0.5,
        explicit_column_widths   = "0.333, 0.5, 0.667, 1.0",
        fullscreen_on_one_column = true, -- a lone window fills the screen
        focus_fit_method         = 1,    -- scroll only as far as needed
        follow_focus             = true,
        wrap_focus               = false,
        wrap_swapcol             = false,
    },

    master  = { new_status = "slave" },

    group = {
        col = {
            border_active   = "rgba(" .. mauve .. "ff)",
            border_inactive = "rgba(" .. surface1 .. "80)",
        },
        groupbar = {
            font_size           = 11,
            height              = 20,
            gradients           = true,
            gradient_rounding   = 8,
            indicator_height    = 0,
            text_color          = "rgba(" .. crust .. "ff)",
            text_color_inactive = "rgba(cdd6f4ff)",
            col = {
                active   = "rgba(" .. mauve .. "ff)",
                inactive = "rgba(" .. surface1 .. "ff)",
            },
        },
    },

    misc = {
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        background_color        = "rgba(1e1e2eff)",
        focus_on_activate       = true,
    },
})

-- Short and mostly monotonic: motion should show where things went, not
-- make you wait. Workspaces slide vertically to match the 3-finger swipe.
hl.curve("out",  { type = "bezier", points = { { 0.23, 1 },   { 0.32, 1 } } })
hl.curve("soft", { type = "bezier", points = { { 0.5, 0.5 },  { 0.75, 1 } } })

hl.animation({ leaf = "global",           enabled = true, speed = 4,   bezier = "out" })
hl.animation({ leaf = "windows",          enabled = true, speed = 3.5, bezier = "out" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 3,   bezier = "out",  style = "popin 90%" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 1.5, bezier = "soft", style = "popin 90%" })
hl.animation({ leaf = "fade",             enabled = true, speed = 2,   bezier = "soft" })
hl.animation({ leaf = "border",           enabled = true, speed = 3,   bezier = "out" })
hl.animation({ leaf = "layers",           enabled = true, speed = 2,   bezier = "out",  style = "fade" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 3,   bezier = "out",  style = "slidevert" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.5, bezier = "out",  style = "slidevert" })


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        repeat_delay = 300,
        repeat_rate  = 40,

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            tap_and_drag         = true,
            drag_lock            = 1,    -- lifting briefly doesn't drop the drag
            clickfinger_behavior = true, -- 2-finger press = right, 3 = middle
            disable_while_typing = true,
            scroll_factor        = 0.6,
        },
    },

    gestures = {
        workspace_swipe_distance           = 250,
        workspace_swipe_cancel_ratio       = 0.3,
        workspace_swipe_min_speed_to_force = 15,
        workspace_swipe_create_new         = true,
    },

    binds = {
        scroll_event_delay          = 150,
        movefocus_cycles_fullscreen = true, -- arrows can leave a fullscreen window
    },
})


------------------
---- GESTURES ----
------------------
-- Keep the list in hypr/gestures.txt in sync: it is what SUPER + H shows.

local function run(dispatcher)
    return function() hl.dispatch(dispatcher) end
end

-- 3 fingers: move around. These two follow your fingers 1:1.
hl.gesture({ fingers = 3, direction = "horizontal", action = "scroll_move" })
hl.gesture({ fingers = 3, direction = "vertical",   action = "workspace" })

-- 3-finger pinch: fullscreen in and out.
hl.gesture({ fingers = 3, direction = "pinchout", action = run(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" })) })
hl.gesture({ fingers = 3, direction = "pinchin",  action = run(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "unset" })) })

-- 4 fingers: overview, drop-down terminal, reorder columns.
hl.gesture({ fingers = 4, direction = "up",    action = toggleOverview })
hl.gesture({ fingers = 4, direction = "down",  action = toggleTerminal })
hl.gesture({ fingers = 4, direction = "left",  action = run(hl.dsp.layout("swapcol l")) })
hl.gesture({ fingers = 4, direction = "right", action = run(hl.dsp.layout("swapcol r")) })

-- SUPER + pinch magnifies the screen. A plain 2-finger pinch is left alone
-- so page zoom keeps working in Firefox and friends.
hl.gesture({ fingers = 2, direction = "pinch", mods = mod, action = "cursor_zoom", zoom_level = 1, mode = "live" })


---------------------
---- KEYBINDINGS ----
---------------------
-- Every bind takes a "Section: what it does" description; SUPER + H is
-- generated from these, so there is no cheat sheet to keep up to date.

local function bind(keys, action, desc, opts)
    opts = opts or {}
    opts.description = desc
    return hl.bind(keys, action, opts)
end

local function sh(cmd) return hl.dsp.exec_cmd(cmd) end

-- Pick a dispatcher according to the layout of the current workspace.
local function byLayout(actions)
    return function()
        local ws = hl.get_active_special_workspace() or hl.get_active_workspace()
        local action = ws and actions[ws.tiled_layout]
        if action then hl.dispatch(action) end
    end
end

-- Apps
bind(mod .. " + Q",      sh(terminal),                          "Apps: Terminal")
bind(mod .. " + Return", sh(terminal),                          "Apps: Terminal")
bind(mod .. " + E",      sh(fileManager),                       "Apps: File manager")
bind(mod .. " + B",      sh(browser),                           "Apps: Browser")
bind(mod .. " + A",      sh(rofi .. " -show drun"),             "Apps: Launcher")
bind(mod .. " + Space",  sh(rofi .. " -show drun"),             "Apps: Launcher")
bind(mod .. " + W",      sh(rofi .. " -show window"),           "Apps: Find an open window")

-- Session
bind(mod .. " + H",         sh(scripts .. "/keys.sh"),          "Session: This cheat sheet")
bind(mod .. " + N",         sh("swaync-client -t -sw"),         "Session: Notifications and quick settings")
bind(mod .. " + SHIFT + N", sh("swaync-client -d -sw"),         "Session: Do not disturb")
bind(mod .. " + L",         sh("loginctl lock-session"),        "Session: Lock")
bind(mod .. " + M",         sh(scripts .. "/power.sh"),         "Session: Power menu")
bind(mod .. " + R",         hl.dsp.reload_config(),             "Session: Reload Hyprland")

-- Windows
bind(mod .. " + C",         hl.dsp.window.close(),              "Windows: Close")
bind(mod .. " + V",         hl.dsp.window.float({ action = "toggle" }), "Windows: Float / tile")
bind(mod .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), "Windows: Fullscreen")
bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),  "Windows: Maximize (keep bar)")
bind(mod .. " + P",         hl.dsp.window.pin(),                "Windows: Pin floating window on every workspace")
bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, "Windows: Next window")
bind("ALT + SHIFT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end, "Windows: Previous window")

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    bind(mod .. " + " .. dir,         hl.dsp.focus({ direction = dir }),       "Windows: Focus " .. dir)
    bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }), "Windows: Move " .. dir)
end

-- Resize from the keyboard; hold to repeat.
for dir, d in pairs({ left = { -60, 0 }, right = { 60, 0 }, up = { 0, -60 }, down = { 0, 60 } }) do
    bind(mod .. " + ALT + " .. dir, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }),
        "Windows: Resize " .. dir, { repeating = true })
end

-- Columns (the scrolling tape)
bind(mod .. " + equal",        hl.dsp.layout("colresize +conf"), "Columns: Wider (1/3, 1/2, 2/3, full)")
bind(mod .. " + minus",        hl.dsp.layout("colresize -conf"), "Columns: Narrower")
bind(mod .. " + comma",        hl.dsp.layout("swapcol l"),       "Columns: Move column left")
bind(mod .. " + period",       hl.dsp.layout("swapcol r"),       "Columns: Move column right")
bind(mod .. " + bracketleft",  hl.dsp.layout("consume_or_expel prev"), "Columns: Stack into / out of the left column")
bind(mod .. " + bracketright", hl.dsp.layout("consume_or_expel next"), "Columns: Stack into / out of the right column")
bind(mod .. " + O",            hl.dsp.layout("fit visible"),     "Columns: Fit visible columns to the screen")
bind(mod .. " + J", byLayout({
    scrolling = hl.dsp.layout("center"),
    master    = hl.dsp.layout("rollnext"),
}), "Columns: Center column (master layout: roll)")

-- Tabs
bind(mod .. " + T",         hl.dsp.group.toggle(), "Tabs: Turn window into a tab group / ungroup")
bind(mod .. " + G",         hl.dsp.group.next(),   "Tabs: Next tab")
bind(mod .. " + SHIFT + G", hl.dsp.group.prev(),   "Tabs: Previous tab")

-- Workspaces
bind(mod .. " + Tab",   toggleOverview,                                "Workspaces: Overview (drag windows between them)")
bind(mod .. " + grave",     toggleTerminal,                                       "Workspaces: Drop-down terminal")
bind(mod .. " + S",         toggleSpecial("magic"),                               "Workspaces: Scratchpad")
bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }), "Workspaces: Send window to scratchpad")
bind(mod .. " + CTRL + down", hl.dsp.focus({ workspace = "r+1" }), "Workspaces: Next")
bind(mod .. " + CTRL + up",   hl.dsp.focus({ workspace = "r-1" }), "Workspaces: Previous")
bind(mod .. " + CTRL + SHIFT + down", hl.dsp.window.move({ workspace = "r+1" }), "Workspaces: Take window to next")
bind(mod .. " + CTRL + SHIFT + up",   hl.dsp.window.move({ workspace = "r-1" }), "Workspaces: Take window to previous")
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }),       "Workspaces: Go to " .. i)
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Workspaces: Take window to " .. i)
end

-- Trackpad / mouse with SUPER held
bind(mod .. " + mouse_down",  hl.dsp.focus({ workspace = "e+1" }),     "Trackpad: Next workspace")
bind(mod .. " + mouse_up",    hl.dsp.focus({ workspace = "e-1" }),     "Trackpad: Previous workspace")
bind(mod .. " + mouse:272",       hl.dsp.window.drag(),   "Trackpad: Drag to move window",   { mouse = true })
bind(mod .. " + mouse:273",       hl.dsp.window.resize(), "Trackpad: Drag to resize window", { mouse = true })
-- Two-finger-click drags are awkward, so SUPER + ALT + plain drag resizes too.
bind(mod .. " + ALT + mouse:272", hl.dsp.window.resize(), "Trackpad: Drag to resize window", { mouse = true })

-- Capture
bind("Print",               sh("hyprshot -m output"), "Capture: Screen")
bind("SHIFT + Print",       sh("hyprshot -m region"), "Capture: Region")
bind(mod .. " + Print",     sh("hyprshot -m window"), "Capture: Window")
bind(mod .. " + SHIFT + A", sh("hyprshot -m region --raw | swappy -f -"), "Capture: Region, then annotate")
bind(mod .. " + SHIFT + C", sh("hyprpicker -a"),      "Capture: Pick a color")
bind(mod .. " + SHIFT + V", sh("cliphist list | " .. rofi .. " -dmenu -p Clipboard | cliphist decode | wl-copy"), "Capture: Clipboard history")

-- Media keys: these work on the lock screen and show an on-screen level.
local held, locked = { locked = true, repeating = true }, { locked = true }
local function media(key, cmd, desc, base)
    bind(key, sh(cmd), "Media: " .. desc, { locked = base.locked, repeating = base.repeating })
end
media("XF86AudioRaiseVolume",  scripts .. "/osd.sh volume up",       "Volume up",       held)
media("XF86AudioLowerVolume",  scripts .. "/osd.sh volume down",     "Volume down",     held)
media("XF86AudioMute",         scripts .. "/osd.sh volume mute",     "Mute",            locked)
media("XF86AudioMicMute",      scripts .. "/osd.sh mic mute",        "Mute microphone", locked)
media("XF86MonBrightnessUp",   scripts .. "/osd.sh brightness up",   "Brightness up",   held)
media("XF86MonBrightnessDown", scripts .. "/osd.sh brightness down", "Brightness down", held)
media("XF86AudioNext",  "playerctl next",       "Next track",     locked)
media("XF86AudioPrev",  "playerctl previous",   "Previous track", locked)
media("XF86AudioPlay",  "playerctl play-pause", "Play / pause",   locked)
media("XF86AudioPause", "playerctl play-pause", "Play / pause",   locked)


-------------
---- LID ----
-------------

-- Docked with the lid shut: turn the panel off so its workspaces move to the
-- external screen. logind (modules/system/laptop.nix) handles the undocked
-- case by suspending or locking.
hl.bind("switch:on:Lid Switch", function()
    if #hl.get_monitors() > 1 then
        hl.monitor({ output = laptopPanel.output, disabled = true })
    end
end, { locked = true })
hl.bind("switch:off:Lid Switch", function()
    hl.monitor(laptopPanel)
end, { locked = true })
-- Undocked while shut: bring the panel back so there is always a screen.
hl.on("monitor.removed", function(m)
    if m and m.name ~= laptopPanel.output then hl.monitor(laptopPanel) end
end)


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Small utility windows and dialogs float, centered, instead of taking a column.
hl.window_rule({
    name  = "float-utilities",
    match = { class = "^(org\\.pulseaudio\\.pavucontrol|nm-connection-editor|\\.?blueman-manager.*|org\\.kde\\.polkit.*|hyprpolkitagent|xdg-desktop-portal-gtk|swappy)$" },
    float  = true,
    center = true,
})

-- Picture-in-picture: small, bottom right, on every workspace.
hl.window_rule({
    name  = "picture-in-picture",
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
    size  = { "monitor_w * 0.28", "monitor_w * 0.1575" },
    move  = { "monitor_w * 0.71", "monitor_h - monitor_w * 0.1575 - 16" },
})

-- Drop-down terminal. size/move take {expr, expr}; "NN%" strings no-op here.
hl.window_rule({
    name  = "scratchpad-terminal",
    match = { class = "^(scratchterm)$" },
    float = true,
    size  = { "monitor_w * 0.80", "monitor_h * 0.60" },
    move  = { "monitor_w * 0.10", "monitor_h * 0.06" },
})

-- Frosted bar, launcher and notification panel. ignore_alpha keeps the blur
-- out of their fully transparent margins.
hl.layer_rule({ name = "blur-bar",    match = { namespace = "^waybar$" },   blur = true, ignore_alpha = 0.2 })
hl.layer_rule({ name = "blur-rofi",   match = { namespace = "^rofi$" },     blur = true, ignore_alpha = 0.2, dim_around = true })
hl.layer_rule({ name = "blur-swaync", match = { namespace = "^swaync-.*" }, blur = true, ignore_alpha = 0.2 })
