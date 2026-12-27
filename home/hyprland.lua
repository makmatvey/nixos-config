local home = os.getenv("HOME")
local function run(command)
    return hl.dsp.exec_cmd(command)
end

hl.monitor({ output = "desc:Microstep MSI G255F", mode = "1920x1080@180", position = "auto", scale = 1 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        accel_profile = "flat",
        sensitivity = -0.125,
    },
    general = {
        layout = "dwindle",
        gaps_in = 4,
        gaps_out = 8,
        border_size = 2,
        resize_on_border = true,
        col = {
            active_border = "rgba(8ed6ffff)",
            inactive_border = "rgba(343b44ff)",
        },
    },
    decoration = {
        rounding = 11,
        blur = { enabled = true, size = 4, passes = 2 },
        shadow = { enabled = true, range = 12, render_power = 3, color = "rgba(04060999)" },
    },
    dwindle = { preserve_split = true },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true, background_color = "rgb(040b16)" },
})
hl.curve("settle", { type = "bezier", points = { {0.18, 0.85}, {0.25, 1.0} } })
hl.animation({ leaf = "global", enabled = true, speed = 2.6, bezier = "settle" })
-- Open at the final size. Only the opacity changes on entry and exit.
hl.curve("gentle", { type = "bezier", points = { {0.21, 0.45}, {0.30, 1.0} } })
hl.animation({ leaf = "windows", enabled = true, speed = 1.6, bezier = "gentle", style = "popin 100%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.4, bezier = "gentle" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.1, bezier = "gentle" })
-- The dock draws its own transition. Avoid a second compositor animation.
hl.layer_rule({ match = { namespace = "^graphite-(dock|trigger)$" }, no_anim = true })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "settle", style = "slidefade 12%" })

hl.on("hyprland.start", function()
    hl.exec_cmd(home .. "/.local/bin/desktop-panel")
end)

-- Keep client-side maximize requests from covering neighboring tiles.
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

local mod = "SUPER + "
hl.bind(mod .. "Q", hl.dsp.window.close())
hl.bind(mod .. "Return", run("kitty --single-instance --instance-group desktop"))
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("ALT + TAB", hl.dsp.focus({ last = true }))
hl.bind(mod .. "R", run("graphite-apps"))
hl.bind(mod .. "SPACE", run("graphite-apps"))
hl.bind(mod .. "E", run("thunar"))
hl.bind(mod .. "B", run("firefox"))
hl.bind(mod .. "D", run("code"))
hl.bind(mod .. "F1", run("fuzzel --dmenu --width=58 --lines=12 --prompt=\"Keys  \" < ~/.config/hypr/shortcuts.txt > /dev/null"))
hl.bind(mod .. "T", run("Telegram"))
hl.bind(mod .. "Y", run("firefox --new-window https://www.youtube.com/"))
hl.bind(mod .. "A", run("kitty --class codex --hold -e codex"))
hl.bind(mod .. "P", run("pavucontrol"))
local capture = run("area=$(slurp) && grim -g \"$area\" - | wl-copy")
hl.bind(mod .. "SHIFT + S", capture)
hl.bind(mod .. "L", run("hyprlock --immediate-render"))
hl.bind(mod .. "F", hl.dsp.window.fullscreen())
hl.bind(mod .. "V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. "SHIFT + M", run("graphite-power"))
hl.bind(mod .. "mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. "mouse:273", hl.dsp.window.resize(), { mouse = true })

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. dir, hl.dsp.focus({ direction = dir }))
    hl.bind(mod .. "SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end
for i = 1, 10 do
    local key = tostring(i % 10)
    hl.bind(mod .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. "SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind("XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
hl.bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))
hl.bind("Print", capture)

local steps = { left = {-40, 0}, right = {40, 0}, up = {0, -40}, down = {0, 40} }
for dir, step in pairs(steps) do
    hl.bind(mod .. "CTRL + " .. dir, hl.dsp.window.resize({
        x = step[1], y = step[2], relative = true,
    }), { repeating = true })
end
hl.bind("XF86AudioPlay", run("playerctl play-pause"))
hl.bind("XF86AudioNext", run("playerctl next"))
hl.bind("XF86AudioPrev", run("playerctl previous"))
hl.bind(mod .. "SHIFT + SPACE", run("playerctl play-pause"))
hl.bind(mod .. "SHIFT + V", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))
