-- Minimal Hyprland for the LOGIN screen: greetd starts it (greeter/session.sh)
-- as the "greeter" user, it runs the Quickshell greeter (greeter.qml) and
-- exits when it quits (after a login, or if it crashes — greetd then starts
-- it again).
--
-- Installed to /var/lib/qs-greeter/hypr/ by greeter/update.sh, next to copies
-- of your ~/.config/hypr/user/variables.lua and monitors.lua (same monitor
-- layout as your session).

require("variables")
require("monitors")

hl.config({
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "0x000000",
    },
    animations = { enabled = false },
    ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
    },
})

-- Copy of your cursor theme (greeter/update.sh)
hl.env("XCURSOR_PATH", "/var/lib/qs-greeter/icons:/usr/share/icons")
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "20")

-- Tells the shell it's the login screen (config/Preferences.qml)
hl.env("QS_GREETER", "1")

hl.on("hyprland.start", function()
    hl.exec_cmd("sh -c 'qs -p /var/lib/qs-greeter/shell/greeter.qml; hyprctl dispatch \"hl.dsp.exit()\"'")
end)
