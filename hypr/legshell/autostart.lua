-- LegShell autostart. The shell itself starts with the session (systemd:
-- legshell.service). Your programs go in user/autostart.lua (or, with uwsm,
-- in XDG autostart: https://wiki.archlinux.org/title/XDG_Autostart).

hl.on("hyprland.start", function ()
    hl.exec_cmd("dbus-update-activation-environment --systemd --all")
end)
