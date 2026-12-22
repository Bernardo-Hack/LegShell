# Changelog

Versions follow [semantic versioning](https://semver.org): while LegShell is
0.x, a minor version (0.2, 0.3…) may change settings, binds or file locations;
`update.sh` and the notes here say what to do.

## 0.1.1 — 2026-12-22

Nothing to do when updating: `update.sh` brings it all. The new gestures and
the KeepSecret rule are in the `hypr/user/` models, which only a new install
copies: to get them, turn on `inputs.lua` and `rules.lua` in Settings →
LegShell → Hyprland files (your files are replaced by the models, and kept
in a backup), or copy the parts you want by hand.

### Shell

- **Brightness on laptops**: the laptop's own screen shows up on the
  Brightness page, the brightness keys and the OSD, read from
  `/sys/class/backlight` and set through logind (no root, no extra package).
  It stops at 1%, since 0 can turn the panel fully off.
- **Brightness that never loaded**: outputs that `ddcutil` lists but that
  don't answer DDC/CI ("Invalid display": a laptop's panel, a monitor with
  DDC/CI off; "Phantom display") are left out. A monitor that misses a read
  is tried again (2, 5 and 10 s later), then shows "didn't answer" instead
  of reading forever, and is read again each time the page opens.
- **Audio page**: outputs and inputs with nothing plugged in (a laptop's HDMI
  outputs and headset mic with no cable) are left out, unless one is in use.
  Plugging a cable in shows it. The IPC still lists every device.

### Hyprland config

- **Hyprland files** (Settings → LegShell): a switch per `~/.config/hypr/user/`
  file. The ones turned on are replaced by the repository's model every time
  `update.sh` or `install.sh` runs, yours backed up first in
  `~/.local/state/legshell/user-sync-<date>/`; the others stay yours, as
  before. The list is `~/.config/legshell/user-sync`; IPC `updates
  userFiles` / `setUserSync`.
- `user/inputs.lua` model: touchpad gestures. Four fingers sideways switch
  workspaces, four fingers down open the `Super+S` scratchpad, three fingers
  sideways scroll a scrolling workspace and a three-finger pinch zooms at
  the cursor. A swipe switches at 30% of the way, and a whole workspace is
  150 px of swipe.
- `user/rules.lua` model: KeepSecret floats at 65% of the monitor.

### Install

- **Coming from Noctalia**: `tools/migrate-noctalia.sh` turns it off in two
  runs, so there's never a moment without a bar or a login screen. The first
  comments out what starts or calls Noctalia in `~/.config/hypr`, stops it
  and points GTK, kitty, alacritty, btop, qt6ct and Dolphin at LegShell's
  colors, with a backup and an `undo.sh`. `--remove`, after a reboot,
  removes its packages and files. `install.sh` offers the first run when it
  finds Noctalia (docs/install.md §4.10).
- `install.sh` asks on a first install whether to set up the login screen
  (`--greeter` still says yes without asking), and says how to switch from
  another login manager (sddm, gdm…) to greetd.
- `update.sh --branch <name>` switches to another branch and updates it
  (`--branch development` to try what isn't released, `--branch main` to go
  back). A local branch that followed nothing now follows the GitHub one
  instead of stopping with "follows no remote branch".

### Docs

- README: the screenshots and docs tables without an empty header row.

## 0.1.0 — 2026-12-08

The first tagged version: a complete replacement for Noctalia on Hyprland with a
Lua config.

### Shell

- **Bar**, one per monitor, each with its own widgets, order and position (top
  or bottom), edited in Settings → Panels or over IPC: system stats, workspaces,
  active window, date with calendar, clock with timer and stopwatch, privacy
  indicator, media player, tray with menus in the shell's style, keep awake,
  notifications, network, volume, power. Floating tooltips on every item.
- **Launcher** with tabs and one search over every section (`Super+Space`
  opens it on All and closes it from any tab): apps, clipboard
  (with pinned items), emojis (Unicode 18, searchable in English and
  Portuguese), media players and per-app volume,
  notifications (grouped by time or app), hardware (audio, brightness, night
  light, network, Bluetooth, power profiles, idle), settings, Hyprland
  shortcuts (`?`), files (`/`), quick commands (`>`) and a calculator with unit
  conversions.
- **System pages** in the launcher:
  - **Network**: download/upload beside a 60 s graph, the cable and the Wi-Fi
    switch, and one collapsible section per Wi-Fi network: the password typed
    in place (with the reason when it fails), connect, disconnect, connect
    automatically (`nmcli`), forget. Hidden networks, a fixed IP and
    enterprise (EAP) networks: Advanced settings, which opens `nmtui`. The
    bar's network icon opens this page.
  - **Audio**: Output, Input and Cards turned off as collapsible sections;
    each device is a volume ring (scroll anywhere over its card, 5% a notch)
    with its sound card's profile (pavucontrol's Configuration tab, through
    `pactl`); cards turned off are listed so they can be turned back on.
  - **Brightness**: one ring per monitor (DDC/CI, 5% a step) with
    0/25/50/75/100% buttons, and the **night light**, whose temperature bar
    grows towards warm from a neutral end (6500 K: hyprsunset doesn't run).
  - **Media**: the mouse wheel over a player's row changes its volume (MPRIS)
    and over an app's row (App volume) that app's volume, 5% a notch.
- **Settings pages**, the options two by two, selects for choices with more
  than two options, few notes (the longer ones in an (i) shown on hover):
  - **Appearance**: Colors, Theme and Font as collapsible sections; the border
    and the texture are one select each (thickness · color, kind · strength).
  - **Panels**: one collapsible section per panel (Bar, Dock, Notifications,
    OSD, Launcher), each header with a summary; custom positions for the
    notifications, the OSD and the launcher.
  - **Wallpaper**: several folders, one collapsible section each, with a
    Remove button in the header and "Add a folder" (`Tab` completes the path;
    IPC `addWallpaperDir`, `removeWallpaperDir`).
  - **LegShell**: the installed version, Update (looks for updates with `git
    fetch` when the page opens, runs `update.sh` in the terminal) with what the
    update brings, and this changelog (IPC `updates check` / `get`). It also
    looks on its own (at start, then every 6 h; can be turned off) and
    notifies a new update once.
- **Notifications** with popups, history and Do not disturb; **OSD** for
  volume, microphone, Caps/Num Lock and media.
- **Window switcher** in a circle around the cursor (`Super+Tab`).
- **Dock** on every monitor (bottom, left or right): pinned apps and the open
  ones, hiding when a window touches it, pin / reorder / close from the dock.
- **Bar with the apps** (Settings → Panels → Bar → Style → Widgets + apps): the widgets
  at the ends and the dock's apps in the middle, per monitor; it can also sit
  at the left or right side, with compact widgets. Each style keeps its own
  position, order and widgets on/off. The `layouts.lua` model
  sets `scrolling.follow_focus = 2`, so clicks on a side bar don't scroll a
  scrolling workspace to the half-hidden column under it.
- **Session menu**, **lock screen** (`ext-session-lock`, PAM) and a **login
  screen** for greetd with the same look.
- **Screenshots** (region, window or screen) opening in swash.
- **Polkit** password dialog.
- **Wallpaper** and **theme**: palettes or colors from the wallpaper (matugen),
  light/dark/automatic, forced colors, your own palettes (from one color with
  matugen, then any of the 16 colors by hand, in `~/.config/legshell/palettes/`);
  the theme is written to GTK, Qt, KDE,
  kitty, alacritty, btop, VSCodium (through the Matugen Theme extension) and
  the zsh prompt with Powerlevel10k (`assets/p10k.zsh`, live). Settings →
  Applications → App themes turns each app on or off and says whether its
  config reads the colors yet. Changes fade: the wallpaper cross-fades into the
  new one, and the colors and the panels' transparency move to the new ones
  together.
- **Themes** (Settings → Appearance → Theme): Default, Glass, Soft, Solid,
  Square, Grain and Paper set at once the corners, the transparency, the blur
  behind the panels, the border (none / thin / bold, subtle or accent color),
  a texture (grain, paper or dots, three strengths), the density (compact /
  normal / spacious), a shadow (soft / strong) under the panels, popups,
  OSD, notifications and dock, and tinted or filled buttons; changing one by hand makes it Custom, which can
  be saved as a theme of your own (and deleted, exported to
  `legshell-themes.json` in your Documents folder and imported from it). The blur is switched live
  (`hyprctl eval` on the `legshell_blur` layer rule).
- Terminal colors from the wallpaper reach a minimum contrast with the
  background (5.5:1, 7:1 the bright ones): green, cyan and yellow no longer
  wash out on a light terminal. In light mode kitty is at least 90% opaque.
- Settings for corners, transparency, font, text size, panel positions and
  sizes, weather city, terminal, language (Portuguese and English) and the
  computer's date and time.
- IPC for everything (`qs -c legshell ipc call …`).

### Hyprland config

- `hypr/legshell/` is updated with LegShell: what the shell needs
  (`shell.lua`: its keys, the launcher submap, the lock screen settings, the
  blur and the screenshot editor's rule; `autostart.lua`) and the general
  window rules (`rules.lua`: dialogs and utility windows float,
  Picture-in-Picture, apps kept solid, the XWayland drag fix). The look,
  animations, layouts, workspaces, the window/workspace/app binds and the
  game/app rules are models in `hypr/user/`, copied once into
  `~/.config/hypr/user/` and yours from then on.
- The windows follow the shell's look, set live by the shell over
  `user/decorations.lua`: the same shadow as its panels (Settings → Appearance
  → Shadow, in the theme's shadow color) and the theme's colors on the border
  and glow (primary on the focused window, outline on the others, as
  see-through as the panels' border) and the panels' rounded corners.
  `legshell_window_shadow`, `legshell_window_border` or
  `legshell_window_rounding = false` in a `user/` file keeps yours.
- The models are the author's own setup: master/scrolling/dwindle workspaces
  (1–2 on the main monitor, 3 on the second, a scrolling scratchpad on
  `Super+S`), wheel binds, a cursor zoom (`Super+Ctrl+Alt+wheel`), rules for
  games/Steam and common apps. What depends on the computer is filled in:
  `user/variables.lua` finds the monitors when the config loads
  (`MONITOR1`/`MONITOR2`, left to right) and `install.sh` writes the monitors'
  modes and the keyboard layout.
- Installs from before this version: `update.sh` adds LegShell's binds and
  rules to the top of your `user/binds.lua` and `user/rules.lua`, its default
  values to the end of `user/variables.lua`, and copies the new
  `user/animations.lua`, `decorations.lua` and `misc.lua` (your files as they
  were: `~/.local/state/legshell/user-before-<date>/`). The result loads the
  same settings as before.

### Install

- `install.sh` with two modes: **full** (LegShell's Hyprland config, your old
  one backed up) or **`--integrate`** (keeps your `hyprland.lua` and adds only
  what the shell needs). Installs packages from `packages.txt`, the services
  and, optionally, the login screen; checks the config with Hyprland before
  applying it.
- `install.sh` runs straight from GitHub too (`curl -fsSL .../install.sh | bash`):
  with no clone next to it, it clones LegShell into `~/.local/share/legshell`
  (or `LEGSHELL_DIR`) and installs from there.
- `update.sh` (fast-forward pull + install again) and `uninstall.sh` (restores
  your Hyprland config and services).
- `tools/migrate-old-layout.sh` for setups from before the installer.
- `tools/check.sh` for static checks before committing.
