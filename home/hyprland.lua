local home = os.getenv("HOME")
local function run(command)
    return hl.dsp.exec_cmd(command)
end

hl.monitor({ output = "DP-2", mode = "1920x1080@180", position = "auto", scale = 1 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    input = {
        kb_layout = "us,ru",
        kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
    },
    general = {
        layout = "dwindle",
        gaps_in = 4,
        gaps_out = 10,
        border_size = 2,
        resize_on_border = true,
        col = {
            active_border = "rgba(7eabeaff)",
            inactive_border = "rgba(243550ff)",
        },
    },
    decoration = {
        rounding = 9,
        blur = { enabled = true, size = 4, passes = 2 },
        shadow = { enabled = true, range = 12, render_power = 3, color = "rgba(03091465)" },
    },
    dwindle = { preserve_split = true },
    misc = { disable_hyprland_logo = true, disable_splash_rendering = true },
})
hl.curve("settle", { type = "bezier", points = { {0.18, 0.85}, {0.25, 1.0} } })
hl.animation({ leaf = "global", enabled = true, speed = 2.2, bezier = "settle" })
hl.animation({ leaf = "windows", enabled = true, speed = 2.4, bezier = "settle", style = "popin 97%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 2, bezier = "settle", style = "slidefade 12%" })

hl.on("hyprland.start", function()
    hl.exec_cmd(home .. "/.local/bin/desktop-panel")
end)

local mod = "SUPER + "
hl.bind(mod .. "Q", run("kitty"))
hl.bind(mod .. "Return", run("kitty"))
hl.bind(mod .. "C", hl.dsp.window.close())
hl.bind(mod .. "R", run("fuzzel"))
hl.bind(mod .. "SPACE", run("fuzzel"))
hl.bind(mod .. "E", run("thunar"))
hl.bind(mod .. "B", run("firefox"))
hl.bind(mod .. "D", run("code"))
hl.bind(mod .. "N", run("swaync-client -t -sw"))
hl.bind(mod .. "L", run("hyprlock"))
hl.bind(mod .. "F", hl.dsp.window.fullscreen())
hl.bind(mod .. "V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. "SHIFT + M", run("hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mod .. "mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. "mouse:273", hl.dsp.window.resize(), { mouse = true })

for _, dir in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. dir, hl.dsp.focus({ direction = dir }))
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
hl.bind("Print", run("grim -g \"$(slurp)\" - | wl-copy"))
