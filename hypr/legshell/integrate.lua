-- LegShell for an existing Hyprland config (install.sh --integrate adds
-- require("legshell.integrate") to the end of your hyprland.lua). Brings only
-- what the shell needs: its keys, the lock screen settings and the blur behind
-- its panels (shell.lua), and the session environment for systemd
-- (autostart.lua). Your look, animations, monitors, input and other binds stay
-- yours.
--
-- Its keys: Super+Space/D/V/./N/X/Z/A (launcher tabs), Super+Tab, Print,
-- Super+L, Super+Alt+C, the volume/media/brightness keys, Caps/Num Lock.
-- A key you already use for something else clashes with LegShell's: move
-- yours to another key — install.sh lists the clashes it finds.

require("legshell.shell")
require("legshell.autostart")
