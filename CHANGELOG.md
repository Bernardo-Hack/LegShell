# Changelog

Versions follow [semantic versioning](https://semver.org): while LegShell is
0.x, a minor version (0.2, 0.3…) may change settings, binds or file locations;
`update.sh` and the notes here say what to do.

## Unreleased

### Changed

- **Settings → Panels** replaces "Bar and dock" and "Position": one collapsible
  section per panel (Bar, Dock, Notifications, OSD, Launcher), each header with
  a summary of its settings. The bar's on/off is a **Bar enabled** switch, its
  widget sections sit side by side, and the OSD and launcher have their custom
  position button beside the position select.
- Settings pages lay out more options two by two (Appearance, Language & time,
  Power → When idle). Choices with more than two options are selects; the
  theme mode stays three buttons.
- **Appearance:** the blur is a switch after the transparency presets; the
  matugen style only shows with Wallpaper as the color source.
- **Language & time:** the note about the motherboard clock moved into an (i)
  next to its title, shown on hover.
- **Appearance:** Colors, Theme and Font are collapsible sections; the Font
  page moved into it.
- **Audio:** Output, Input and Cards turned off are collapsible sections (only
  Output starts open).
- Fewer explanatory notes: Font, Power (Keep awake), New palette, Wi-Fi
  password and Forget this network.
- **Appearance → Theme:** Border and Border color are one select, so are
  Texture and its strength; Shadow comes last.
- **Panels → Notifications:** Custom position… beside Position, like the OSD;
  the "drag the card" note left both.
- **Audio / Brightness:** the mouse wheel works anywhere over a device's card
  (not only the ring), and brightness moves 5% a step (was 10%).
- **Media:** the mouse wheel over a player's row changes its volume (MPRIS,
  when the player has one) and over an app's row (App volume) that app's
  volume, ±5% a notch.
- **Night light:** the temperature bar grows towards warm (it grew towards
  cold) and its left end is neutral (6500 K, was 6000 K: hyprsunset isn't run
  there, so the colors are exactly the normal ones); `→` and a wheel notch
  move 250 K.
- Sliders add up the wheel's pieces (smooth-scrolling mice, touchpads) so one
  notch is one step.
- **Wallpaper → Add a folder:** `Tab` completes the path.
- **Panels:** every section starts closed (Bar used to start open).
- The installed font list is a binding (`Preferences.installedFonts`): filling
  a cache while the launcher computed its rows logged a binding loop.

### Added

- **Wi-Fi without nmtui** (Sistema → Rede): one collapsible section per
  network, the password typed in place (with the reason when it fails), connect
  automatically, forget. Advanced settings still open `nmtui`. The bar's network
  icon opens this page instead of `nmtui`.
- **Audio:** devices as volume rings, each with its sound card's profile
  (pavucontrol's Configuration tab, through `pactl`); cards turned off are
  listed so they can be turned back on.
- **Brightness:** one ring per monitor, with the preset buttons under it.
- **Wallpaper:** several folders, one collapsible section each, with a Remove
  button in the header and "Add a folder" at the end (IPC `addWallpaperDir`,
  `removeWallpaperDir`).

## 0.1.0 — 2026-12-08

The first tagged version: a complete replacement for Noctalia on Hyprland with a
Lua config.

### Shell

- **Bar**, one per monitor, each with its own widgets, order and position (top
  or bottom), edited in Settings → Bar and dock or over IPC: system stats, workspaces,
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
- **Notifications** with popups, history and Do not disturb; **OSD** for
  volume, microphone, Caps/Num Lock and media.
- **Window switcher** in a circle around the cursor (`Super+Tab`).
- **Dock** on every monitor (bottom, left or right): pinned apps and the open
  ones, hiding when a window touches it, pin / reorder / close from the dock.
- **Bar with the apps** (Settings → Bar and dock → Style → Widgets + apps): the widgets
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
  kitty, alacritty, btop and VSCodium (through the Matugen Theme extension).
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
- `update.sh` (fast-forward pull + install again) and `uninstall.sh` (restores
  your Hyprland config and services).
- `tools/migrate-old-layout.sh` for setups from before the installer.
- `tools/check.sh` for static checks before committing.
