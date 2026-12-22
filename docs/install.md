# Installing LegShell

The [quick install](../README.md#quick-install) does all of this by itself;
this page lists what it installs and changes, and how to do it by hand.
How to use the shell once it runs: [usage.md](usage.md).

- [1. Packages](#1-packages)
- [2. Getting the folder](#2-getting-the-folder)
- [3. Hyprland](#3-hyprland)
- [4. Manual install, step by step](#4-manual-install-step-by-step) (NVIDIA: 4.8, coming from Noctalia: 4.10)
- [5. First start and checks](#5-first-start-and-checks)
- [6. What depends on the hardware](#6-what-depends-on-the-hardware)
- [7. Moving to another computer](#7-moving-to-another-computer-optional)
- [8. Common problems](#8-common-problems)

---

## 1. Packages

(`install.sh` installs these from `packages.txt`.)

### Required

```sh
sudo pacman -S --needed quickshell hyprland uwsm xdg-desktop-portal-hyprland \
    pipewire pipewire-pulse wireplumber networkmanager polkit \
    wl-clipboard cliphist pavucontrol fd libnotify xdg-utils \
    noto-fonts noto-fonts-emoji ttf-fantasque-nerd \
    power-profiles-daemon upower ddcutil hyprsunset bluez bluez-utils \
    hypridle cava swash matugen adw-gtk-theme qt6ct
```

| Package | What for |
|---|---|
| `quickshell` | the shell itself (the `qs` command) |
| `hyprland` (≥ 0.57, **Lua** config) | workspaces, active window, launcher submap, auto-paste (`hyprctl eval`) |
| `uwsm` | the session; the launcher starts apps with `uwsm app --` (like the Hyprland binds) |
| `xdg-desktop-portal-hyprland` | Hyprland's portal (screen sharing, the apps' file picker) |
| `pipewire` + `pipewire-pulse` + `wireplumber` | volume, microphone mute, volume OSD, audio in the Hardware section; `pipewire-pulse` is what `pavucontrol` uses |
| `networkmanager` | network indicator, Network page (Wi-Fi, saved networks via `nmcli`; `nmtui` for the advanced settings) |
| `polkit` | administrator password agent (the shell's password dialog) |
| `wl-clipboard` + `cliphist` | clipboard history (recorded by `cliphist.service`, section 3.1) and the "copy" of screenshots/emojis |
| `xdg-utils` | `xdg-open` (opening files and links) |
| a terminal | the launcher's terminal apps, the network's `nmtui`, `>` commands: uses whichever you have ([section 6](#6-what-depends-on-the-hardware)); `install.sh` only installs `kitty` if there is none |
| `pavucontrol` | right click on the volume |
| `noto-fonts` | text font (`Noto Sans Mono`) |
| `noto-fonts-emoji` | emojis (Emojis tab, notifications, window titles) |
| `ttf-fantasque-nerd` | mono font (`FantasqueSansM Nerd Font`) |
| `fd` | the launcher's file search (`/`) |
| `libnotify` | `notify-send` (end of the timer, testing notifications) |
| `power-profiles-daemon` | power profile (Power saver / Balanced / Performance) in System → Hardware → Power |
| `upower` | battery (laptops) in System → Hardware → Power |
| `ddcutil` | external monitor brightness in System → Hardware → Brightness (the package already installs the udev rule that opens up `/dev/i2c-*`; a laptop's own screen doesn't need it) |
| `hyprsunset` | night light in System → Hardware → Brightness |
| `bluez` + `bluez-utils` | Bluetooth in System → Hardware (afterwards: `systemctl enable --now bluetooth`) |
| `hypridle` | lock / turn off the screens / suspend when idle (section 3.1) |
| `cava` | the visualizer bars in the Media tab |
| `swash` | editor that screenshots open in. Comes from the **CachyOS** repository; on plain Arch, from the AUR |
| `matugen` | colors generated from the wallpaper and the matugen style (System → Appearance; [Theme and colors](usage.md#theme-and-colors)) |
| `adw-gtk-theme` + `qt6ct` | GTK/Qt apps following the theme colors ([usage.md](usage.md#other-apps-colors)) |

The shell **doesn't check** whether these packages are installed: it counts on
them. If one is missing, its feature simply doesn't work (no warning on screen).

**No need to install:** the **Lucide** icon font already ships in the folder
(`assets/fonts/lucide.ttf`). The Qt libraries the shell uses (`qt6-svg`,
`qt6-wayland`...) come as dependencies of `quickshell`.

### Optional

| Package | What for |
|---|---|
| `greetd` + `rsync` | login screen ([usage.md](usage.md#login-screen-greetd)). The shell checks **once, at startup**, whether it is installed (`/var/lib/qs-greeter`) to send the theme there; after installing, reboot (`install.sh` already asks for that) |
| `python` + `npm` | only for updating Lucide ([development.md](development.md#updating-the-lucide-icons)) |

```sh
sudo pacman -S --needed greetd rsync
```

The login screen cursor is `Bibata-Modern-Ice` (from the AUR:
`bibata-cursor-theme-bin`), if it is in `~/.local/share/icons` or `~/.icons`;
without it, the default cursor is used.

---

## 2. Getting the folder

The folder is in the **private** `Bernardo-Hack/quickshell` repository on GitHub:

```sh
gh auth login            # if not logged in yet (private repository)
gh repo clone Bernardo-Hack/quickshell ~/.local/share/legshell
```

Or let `install.sh` get it: run from GitHub, with no clone next to it, it
clones the repository into `~/.local/share/legshell` (another folder:
`LEGSHELL_DIR=...`; another repository: `LEGSHELL_GIT=<url>`) with `git`,
installing it first if it's missing, and then runs the `install.sh` in there
with the same options. Its questions still come to the terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/Bernardo-Hack/quickshell/main/install.sh | bash -s -- --integrate
```

Run that way again, it updates the folder (`git pull --ff-only`) and installs
again; a folder there that isn't LegShell stops it. With `--dry-run` it clones
into a temporary folder, shows what it would do and deletes it.

(Without git: copy the whole folder to `~/.local/share/legshell/` with `rsync`, a USB stick...) Then the links from "Repository layout" in [development.md](development.md#repository-layout).

- **Don't copy** `.qmlls.ini`: it is a link Quickshell generates itself (it
  points to `/run/user/...` and would be a broken link on the other machine).
  `.gitignore` already leaves it out.

---

## 3. Hyprland

LegShell ships this ready (see "Repository layout" in [development.md](development.md#repository-layout)).
Everything the shell needs from Hyprland is in `legshell/shell.lua`, which the
full config loads and `install.sh --integrate` hooks into an existing one. The
full config also loads `legshell/rules.lua`, the general window rules (dialogs
and utility windows float, Picture-in-Picture, apps kept solid), updated with
LegShell. The rest of LegShell's config (look, animations, layouts, workspaces,
binds, game and app rules) is copied once into your `~/.config/hypr/user/` and
is yours from then on, unless you choose to sync it: the files turned on in
Settings → LegShell → **Hyprland files** (listed in
`~/.config/legshell/user-sync`, one name per line) are replaced by the
repository's model every time `install.sh` or `update.sh` runs. Yours is kept
first in `~/.local/state/legshell/user-sync-<date>/`. `monitors.lua` and
`inputs.lua` are rewritten as on a first install (the monitors as they are
now, the keyboard layout from `localectl`); `monitors.lua` is skipped when
Hyprland isn't running. This section explains each
part.

**What the shell needs, and what is yours:**

| | Where | Without it |
|---|---|---|
| The `qs-launcher` submap | `legshell/shell.lua` | with the launcher open, Hyprland's binds fire instead of reaching it |
| The keys that call the shell (launcher tabs, `Super+Tab`, `Print`, `Super+L`, `Super+Alt+C`, volume/media/brightness) | `legshell/shell.lua` | the shell only opens from the bar's buttons; the hardware keys do nothing |
| `dbus-update-activation-environment` | `legshell/autostart.lua` | without uwsm, systemd/D-Bus services don't find the session (with uwsm: already done) |
| `misc.session_lock_xray`, `misc.allow_session_lock_restore` | `legshell/shell.lua` | the lock fades to black; a crash while locked can't be recovered from a TTY |
| Caps/Num Lock `non_consuming` binds | `legshell/shell.lua` | their OSD and the Caps Lock warning come up to 2 s late |
| Blur behind the panels (`layer_rule "legshell"`) | `legshell/shell.lua` | see-through panels show what is behind them sharp; its strength is `decoration.blur` in `user/decorations.lua` |
| The swash rule (floats) | `legshell/shell.lua` | the screenshot editor tiles |
| `legshell_window_shadow`, `legshell_window_border`, `legshell_window_rounding` | `hyprland.lua` (full config only) | the windows keep the shadow, border colors and rounding of `user/decorations.lua` instead of the shell's |
| The `global` animation with a bezier curve | `user/animations.lua` | the shell uses its own 300 ms ease-out |
| General window rules (dialogs and utility windows float, PiP, opacity) | `legshell/rules.lua` (full config only) | nothing the shell notices: undo one by setting the same property in `user/rules.lua` |
| Look, animations, layouts, workspaces, game/app window rules, window/workspace/app binds, apps and colors | `user/decorations.lua`, `animations.lua`, `misc.lua`, `layouts.lua`, `workspaces.lua`, `rules.lua`, `binds.lua`, `variables.lua` | nothing the shell notices: they are taste |

What depends on the computer is not in the models. `user/variables.lua` finds
the monitors itself each time the config loads (`hl.get_monitors()`):
`MONITOR1` and `MONITOR2` are the connected ones, left to right (with one
monitor, `MONITOR2 = MONITOR1`; with none found, `"DP-1"`), used by
`workspaces.lua` (workspaces 1–2 on `MONITOR1`, 3 on `MONITOR2`), `binds.lua`
(`Super+1`/`Super+2`) and `rules.lua`. A monitor plugged in later counts after
`hyprctl reload`. `install.sh` writes `user/monitors.lua` (the monitors' modes
as they are when it runs) and the keyboard layout in `user/inputs.lua`
(`localectl`); the mouse sensitivity is left commented.

Don't start any of these from Hyprland: `qs`, waybar, mako, dunst, swaync,
hyprpaper, swww, hyprlock, a polkit agent, `wl-paste --watch cliphist`,
`hyprsunset` or `hypridle` — the shell, its services and `cliphist.service`
already do those jobs (the shell starts `hyprsunset` itself and writes
`hypridle.conf`). And the config must be Lua (Hyprland ≥ 0.57): the shell sends
Lua dispatchers through `hyprctl eval` / `dispatch`.

### 3.1 Starting the shell: systemd service (recommended)

The shell runs as a **systemd user service**, not from Hyprland's autostart.
A copy of the service is in `systemd/legshell.service` in the repository:

```sh
mkdir -p ~/.config/systemd/user
cp ~/.local/share/legshell/systemd/legshell.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now legshell.service
```

Why systemd:

- **`Restart=on-failure`**: if the shell hangs/crashes, it comes back by itself
  in 1s (and, when it does, takes Hyprland out of the launcher submap if it got
  stuck there).
- **`PartOf=graphical-session.target`**: starts with the graphical session and
  stops on logout.
- Logs in the journal: `journalctl --user -u legshell -f`.
- `systemctl --user restart legshell` to restart.

> **Requirement**: the session must activate `graphical-session.target`. With
> Hyprland started by **uwsm** (the "Hyprland (uwsm-managed)" entry at login),
> that already happens. Without uwsm, use Hyprland's autostart:
> `hl.exec_cmd("qs -c legshell")` inside `hl.on("hyprland.start", ...)` in
> `autostart.lua`.
>
> **Don't use both** at the same time (that would be two bars).

**Clipboard history**: the recording is done by the service that ships with the
`cliphist` package (outside the shell, so the history keeps being recorded even
while the shell is stopped or restarting). The shell only reads it:

```sh
systemctl --user enable --now cliphist.service
```

And a second watcher, **for images only** (`systemd/cliphist-images.service`).
Without it, images copied from GTK apps (swash, image viewers…) don't make it
into the history: they also offer the image as a fake "text" (`text/ico`, just
a newline), which is what `cliphist.service` picks up.

```sh
cp ~/.local/share/legshell/systemd/cliphist-images.service ~/.config/systemd/user/
systemctl --user enable --now cliphist-images.service
```

**Idle (lock, turn off the screens, suspend)**: the timing is done by
`hypridle` (a service that ships with the package). The shell **writes** its
config (`~/.config/hypr/hypridle.conf`, from the times in System → Hardware →
Power) and restarts it when they change. Don't edit that file by hand: it gets
overwritten.

```sh
systemctl --user enable --now hypridle.service
```

> **systemd detail**: everything the shell starts is in its process group, and
> dies with it if the service restarts. That's why apps are started with
> `uwsm app -- ...` (each one becomes its own unit), and the clipboard's
> `wl-copy` runs with `systemd-run --user --scope` (lighter, ~3ms). If you add a
> button that starts a program, use `uwsm app --` too.

### 3.2 Binds and the launcher submap (required)

In `legshell/shell.lua`. Each launcher tab has a key: it opens the launcher on
it; with the launcher open, it switches to it (or closes, if already on it).
The **submap** is required: while the launcher is open, the shell puts
Hyprland in it, and only those keys exist there — the rest of the keyboard
reaches the launcher instead of firing binds.

```lua
-- Launcher tabs (used here AND in the submap). The same keys are shown
-- on the tabs (each provider's "shortcut"): keep them in sync.
local launcherTabs = {
    { mainMod .. " + Space", "all" },
    { mainMod .. " + D",     "apps" },
    { mainMod .. " + V",     "clipboard" },
    { mainMod .. " + period", "emoji" },
    { mainMod .. " + N",     "notifications" },
    { mainMod .. " + X",     "hardware" },
    { mainMod .. " + Z",     "settings" },
    { mainMod .. " + A",     "media" },
}
for _, tab in ipairs(launcherTabs) do
    hl.bind(tab[1], hl.dsp.exec_cmd("qs -c legshell ipc call launcher toggleSection " .. tab[2]))
end

-- Switch windows
hl.bind(mainMod .. " + Tab",         hl.dsp.exec_cmd("qs -c legshell ipc call windows next"))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.exec_cmd("qs -c legshell ipc call windows previous"))

-- Screenshot (region / window / screen)
hl.bind("Print", hl.dsp.exec_cmd("qs -c legshell ipc call screenshot region"))

-- Lock the screen
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("qs -c legshell ipc call lock lock"))

-- Session menu
hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd("qs -c legshell ipc call session toggle"))

-- Launcher submap (keep it at the END of the file, after launcherTabs)
hl.define_submap("qs-launcher", function()
    hl.bind(mainMod .. " + Escape", hl.dsp.submap("reset")) -- emergency exit
    for _, tab in ipairs(launcherTabs) do
        hl.bind(tab[1], hl.dsp.exec_cmd("qs -c legshell ipc call launcher toggleSection " .. tab[2]))
    end
end)
```

> **The name `qs-launcher` must be exactly that**: it is what
> `services/Launcher.qml` turns on/off through `hyprctl eval`.

Extra binds you can create (all through `qs -c legshell ipc call ...`, see
[ipc.md](ipc.md)), for example the volume and media keys:

```lua
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("qs -c legshell ipc call volume up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("qs -c legshell ipc call volume down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("qs -c legshell ipc call volume toggleMute"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("qs -c legshell ipc call mic toggleMute"),    { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("qs -c legshell ipc call media toggle"),   { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("qs -c legshell ipc call media next"),     { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("qs -c legshell ipc call media previous"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("qs -c legshell ipc call brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs -c legshell ipc call brightness down"), { locked = true, repeating = true })
```

And Caps Lock / Num Lock: the key still goes to the apps (`non_consuming`); this
only tells the shell to read the LEDs right away (Caps/Num Lock OSD and the
warning in password fields). Without these lines they still work, but with up
to 2 s of delay:

```lua
local lockKeyOpts = { locked = true, non_consuming = true, ignore_mods = true, submap_universal = true }
hl.bind("Caps_Lock", hl.dsp.exec_cmd("qs -c legshell ipc call keyboard refresh"), lockKeyOpts)
hl.bind("Num_Lock",  hl.dsp.exec_cmd("qs -c legshell ipc call keyboard refresh"), lockKeyOpts)
```

### 3.3 Blur behind the bar and the panels (optional)

With transparency (Settings → Appearance), what is behind shows through sharp.
To blur it (already in `legshell/shell.lua`):

```lua
legshell_blur = hl.layer_rule({
  name = "legshell",
  match = { namespace = "^(quickshell|qs-(launcher|session|osd|notifications|dock|polkit|switcher))$" },
  ignore_alpha = 0.28,   -- doesn't blur the launcher's dimming (alpha 0.15)
  blur = true,
  blur_popups = true,
})
```

The rule is kept in the global `legshell_blur` so the shell can switch it
live (Settings → Appearance → Blur runs
`hyprctl eval 'legshell_blur:set_enabled(false)'`); without the global, that
setting does nothing and the blur stays on.

The blur **strength** is Hyprland's global one (`decoration.blur.size` /
`passes`); with `size = 1` it is barely noticeable. After editing,
`hyprctl reload`.

### 3.4 The windows in the shell's look (optional)

The full config (`hyprland.lua`) sets three globals, and the shell then gives
the windows its look over the values in `user/decorations.lua`
(`shell/services/WindowLook.qml`):

- `legshell_window_shadow = true`: the same shadow as its panels (Settings →
  Appearance → Shadow, in the theme's shadow color), in `decoration.shadow`.
- `legshell_window_border = true`: the theme's colors on the border and the
  glow: primary on the focused window, outline on the others, as
  see-through as the panels' outline (`general.col.active_border` /
  `inactive_border`, `decoration.glow`).
- `legshell_window_rounding = true`: the panels' rounded corners (Settings →
  Appearance → corners) in `decoration.rounding`, with `rounding_power = 2`
  (a quarter circle, as the shell draws them).

It runs `hyprctl eval 'hl.config({ ... })'` when the shadow, the corners or
the theme change (including the automatic light/dark switch) and after each
config reload. To keep your own, set any of them to `false` in a `user/` file. With
`--integrate` none is set, so your look stays yours (set them to `true`
after `require("legshell.integrate")` to have them).

---

## 4. Manual install, step by step

What `install.sh` does, by hand (or to understand what it did). From an
installed Hyprland to the complete shell, in order. Each step points to the
section with the details. **Coming from Noctalia** (CachyOS's "Hyprland +
Noctalia")? Also do step 4.10, after the rest.

### 4.1 Before starting

- **Arch** with **Hyprland ≥ 0.57 with the Lua config**, in `~/.config/hypr/`
  in LegShell's format (`hyprland.lua` + `legshell/` + `user/`).
- Log into Hyprland **through uwsm** (the "Hyprland (uwsm-managed)" session):
  that is what starts the shell through systemd (section 3.1).
- **No other bar or shell** running alongside (waybar, Noctalia, dunst,
  mako…): only one program at a time can be the notification server, the
  polkit agent and the tray "watcher".

### 4.2 Packages

The **Required** command from section 1. The login screen (`greetd` + `rsync`)
is optional: only if you will do step 4.7.

### 4.3 Downloading the shell

To `~/.local/share/legshell`, as in section 2.

### 4.4 Services

The shell and what runs beside it (details in section 3.1):

```sh
mkdir -p ~/.config/systemd/user
cp ~/.local/share/legshell/systemd/legshell.service \
   ~/.local/share/legshell/systemd/cliphist-images.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now legshell.service cliphist.service \
    cliphist-images.service hypridle.service
```

And the system ones, for Bluetooth and the power profile (on CachyOS they may
already be enabled; enabling them again does no harm):

```sh
sudo systemctl enable --now bluetooth.service power-profiles-daemon.service
```

The bar should show up now. If not, see `qs log -c legshell` (section 5).

### 4.5 Hyprland: binds, submap and blur

1. In `shell.lua` (already done with the LegShell config): the launcher keys,
   the **`qs-launcher` submap** (required), window switching, screenshot, lock,
   session menu, volume, media, brightness and Caps/Num Lock (section 3.2).
2. Optional: the blur behind the bar and the panels, also in `shell.lua`
   (section 3.3).
3. `hyprctl reload`.

### 4.6 The other apps' colors

Point GTK, kitty, alacritty, btop and qt6ct at the `quickshell.*` files the
shell generates: the "Other apps' colors" table ([usage.md](usage.md#other-apps-colors)). Pick the palette,
or the wallpaper's colors, in System → Appearance (`Super+Z`).

### 4.7 Login screen (optional)

`install.sh` asks on a first install whether to set it up (no by default;
`--greeter` says yes without asking), and then again before greetd switches to
it. It only shows up if greetd is your login manager: coming from SDDM or GDM,
`install.sh` says so and gives the commands to switch (`sudo systemctl disable
sddm && sudo systemctl enable greetd`, then reboot). By hand:

Test, install and enable it, as in [Login screen (greetd)](usage.md#login-screen-greetd), and
**reboot the PC**. If it doesn't open, the same text explains how to go back to
the previous one from the terminal (`Ctrl+Alt+F2`). The shell checks **once, at
startup**, whether it is installed (to send the theme there); that's why you
reboot after installing.

### 4.8 NVIDIA GPU

PCs with **only NVIDIA** need two variables in the session. Check which GPUs the
PC has:

```sh
ls -d /sys/module/nvidia /sys/module/i915 /sys/module/amdgpu 2>/dev/null
```

- **Only** `/sys/module/nvidia` shows up: pass the variables to the session, at
  the end of `~/.config/uwsm/env` (uwsm reads that file before starting
  Hyprland; `install.sh` already does this):
  ```sh
  export GBM_BACKEND=nvidia-drm
  export EGL_PLATFORM=wayland
  ```

  This shell's login screen already sets both by itself on those PCs
  (`greeter/session.sh`).
- `i915` or `amdgpu` shows up (Intel/AMD, with or without NVIDIA too): **do
  nothing**.

### 4.9 Checking

The commands and the checklist in section 5.

### 4.10 Coming from Noctalia

This shell does everything Noctalia did, so **don't run both together**. In
order: the new shell working first (steps 4.2 to 4.9), Noctalia removed last.
That way you are never left without a bar, a login screen or a session.

`tools/migrate-noctalia.sh` does the steps below for you, in two runs
(`install.sh` offers the first one when it finds Noctalia). The first one turns
Noctalia off: it comments out what still starts or calls it in `~/.config/hypr`
(its autostart line, its keys, its rules; each file is backed up, and it writes
an `undo.sh`), stops it, and points the apps' colors at LegShell's. The second one, with `--remove`, removes the packages and the
leftover files, after checking that the login screen and the NVIDIA variables
don't go with them. `--dry-run` shows what each would do:

```sh
~/.local/share/legshell/tools/migrate-noctalia.sh --dry-run
~/.local/share/legshell/tools/migrate-noctalia.sh
# reboot, log in through LegShell's login screen (if you set it up), then:
~/.local/share/legshell/tools/migrate-noctalia.sh --remove
```

Lines that mention Noctalia in the middle of a larger statement are only
listed, for you to change by hand. By hand, the steps are:

1. **Stop Noctalia.** In `~/.config/hypr/config/autostart.lua`, delete the
   `hl.exec_cmd("noctalia")` line. Replace the binds that still call Noctalia
   (`noctalia msg ...`) with the ones from section 3.2; this command should
   print nothing:

   ```sh
   grep -n "noctalia" ~/.config/hypr/config/*.lua
   ```

   Close Noctalia and start this shell:

   ```sh
   pkill -x noctalia; systemctl --user restart legshell
   hyprctl reload
   ```
2. **App colors.** In step 4.6, replace `noctalia.*` with `quickshell.*` in the
   includes. For Dolphin, in `~/.config/dolphinrc`, replace
   `ColorScheme=noctalia` with `ColorScheme=quickshell`.
3. **Login screen.** Do step 4.7 and only move on after logging in through it:
   `noctalia-greeter` is the fallback until then.
4. **NVIDIA GPU.** The `cachyos-hypr-noctalia` package sets step 4.8's
   variables in `/etc/profile.d/Hyprland.sh`, which goes away with it. On an
   NVIDIA-only PC, do step 4.8 **before** removing the packages.
5. **Remove the packages.** `cachyos-hypr-noctalia` installed **as
   dependencies** things that are still in use: the login screen (`greetd`),
   the session (`uwsm`), Hyprland's portal, brightness (`ddcutil`), screenshots
   (`swash`), `qt6ct`, the calculator... A direct `pacman -Rns` would take all
   of that along. So first mark what stays as explicitly installed:

   ```sh
   sudo pacman -D --asexplicit greetd greetd-agreety uwsm xdg-desktop-portal-hyprland \
       swash grim slurp ddcutil brightnessctl qt6ct wl-clipboard xorg-xhost \
       gnome-keyring adw-gtk-theme nwg-look kde-cli-tools hyprpicker \
       gnome-calculator gnome-text-editor qview cachyos-alacritty-config
   ```

   Then remove (`pacman` shows the list before confirming: it should be only
   the three packages below plus `wlroots0.20` and `libliftoff`, from the old
   greeter):

   ```sh
   sudo pacman -Rns noctalia cachyos-hypr-noctalia noctalia-greeter
   ```

   `greetd` keeps working: `greetd-agreety` also satisfies the dependency
   `noctalia-greeter` used to satisfy.
6. **Leftover files.** Noctalia's settings, state and themes, which nothing
   uses anymore (keep a backup first, if you want):

   ```sh
   rm -rf ~/.config/noctalia ~/.local/state/noctalia ~/.cache/noctalia
   rm -f ~/.config/gtk-3.0/noctalia*.css ~/.config/gtk-4.0/noctalia*.css \
         ~/.config/qt5ct/colors/noctalia.conf ~/.config/qt6ct/colors/noctalia.conf \
         ~/.local/share/color-schemes/noctalia.colors \
         ~/.config/kitty/themes/noctalia.conf ~/.config/alacritty/themes/noctalia.toml \
         ~/.config/btop/themes/noctalia.theme
   ```

   And in Hyprland, in `~/.config/hypr/config/windowrules.lua`, delete the
   `noctalia.Noctalia` window rule and the `hl.layer_rule` named `noctalia`.
   Then `hyprctl reload`.


### 4.11 Coming from the old LegShell layout

Only for setups from before the `install.sh` (the repo in `~/.config/quickshell`, Hyprland in
`~/.config/hypr/config/*.lua`, `quickshell.service`): **don't** `git pull` in
the old folder (the shell moved to `shell/` and the bar would stop starting).
Clone again and run the migration script, which stops the old service, carries
over the shell's settings, keeps the old repo in
`~/.config/quickshell.bak-<date>`, writes your `user/` files from `config/` and
runs `install.sh`:

```sh
gh repo clone Bernardo-Hack/quickshell ~/.local/share/legshell
~/.local/share/legshell/tools/migrate-old-layout.sh --dry-run   # what it would do
~/.local/share/legshell/tools/migrate-old-layout.sh
```

At the end it lists the lines that only exist in your old
`binds`/`windowrules`/... (your own binds and rules), to move to `user/` by
hand, and writes an `undo.sh` that puts everything back as it was.

---

## 5. First start and checks

```sh
systemctl --user status legshell   # should be "active (running)"
qs log -c legshell                 # errors and warnings (WARN/ERROR)
journalctl --user -u legshell -b   # the service's history (crashes, restarts)
qs -c legshell ipc show            # should list: launcher, notifications, session...
notify-send "Test" "Hello"         # a popup should show in the bottom-left corner (the default)
systemctl --user status cliphist   # should be "active (running)"
cliphist list                      # after copying something, should list the history
```

Quick checklist:

- [ ] The bar shows up on every monitor
- [ ] `Super+Space` opens and closes the launcher; `Super+D` / `V` / `N` / `X` / `Z` / `A` switch tabs
- [ ] A notification popup shows up; the bar's bell shows the count
- [ ] Changing the volume shows the OSD
- [ ] Copy some text and see it in the launcher (Clipboard section)

---

## 6. What depends on the hardware

It works without changing anything, but it is worth knowing what may not show
up:

| Feature | Depends on | Without it |
|---|---|---|
| GPU usage (bar) | an **Intel** GPU (`i915` or `xe` driver) | the indicator hides itself |
| CPU temperature (`services/SysInfo.qml`) | the `coretemp` (Intel), `k10temp`/`zenpower` (AMD) sensor | stays at 0 |
| Caps/Num Lock OSD | keyboard LEDs in `/sys/class/leds/*::capslock` | doesn't show up |
| Camera indicator (bar) | a regular USB webcam (`uvcvideo` driver) | the camera icon doesn't show up (microphone and screen still do) |
| Brightness (Hardware, `brightness` IPC) | an **external** monitor with DDC/CI on (in the monitor's menu) + `ddcutil`; a **laptop** screen needs nothing (`/sys/class/backlight`, written through logind) | the brightness items don't show up; a monitor that lists but doesn't answer shows "didn't answer" |
| Night light (Hardware, `nightlight` IPC) | `hyprsunset` (Hyprland), a required package | — |
| Bluetooth (Hardware) | an adapter + `bluetooth.service` running | shows "No adapter" |
| Wi-Fi (Hardware) | a Wi-Fi card managed by NetworkManager | the Wi-Fi items don't show up |
| Terminal apps, `nmtui`, `>` commands | a terminal: the one picked in Settings → Applications, otherwise `$TERMINAL`, otherwise the first one installed (kitty, alacritty, foot, ghostty, wezterm, konsole, gnome-terminal, xterm, xdg-terminal-exec) | with none, tries `kitty` |
| Starting apps through systemd | `uwsm` (each app in its own scope, as in the binds) | apps start directly (Settings → Applications shows which applies) |

Monitors are **not** hardcoded: the bar shows up on every screen and the panels
open on the focused monitor.

---

## 7. Moving to another computer (optional)

| What | Where | Copy it? |
|---|---|---|
| App usage counts (launcher order) | `~/.local/state/quickshell/by-shell/legshell/launcher.json` | optional |
| Language, corners and wallpaper folder | `~/.local/state/quickshell/by-shell/legshell/preferences.json` | optional; without it, the system language and 12 px corners |
| Theme choices and the wallpaper (palette, image, forced colors) | `~/.local/state/quickshell/by-shell/legshell/theme.json` | optional; without it, starts on the `Limine Splash` palette |
| Your palettes | `~/.config/legshell/palettes/` | yes, if you made any |
| Clipboard history | `~/.cache/cliphist/db` | **careful**: it stores everything that was copied, **unencrypted** |

---

## 8. Common problems

- **Hyprland binds stopped working** → the shell probably hung with the
  launcher open (submap active). Press **`Super+Esc`**. The shell also leaves the
  submap by itself every time it starts (and systemd restarts it if it
  crashes).
- **The bar didn't show up at login** → `systemctl --user status legshell` and
  `journalctl --user -u legshell -b`. If the service didn't even try to start,
  the session probably didn't activate `graphical-session.target` (see
  section 3.1).
- **`qs ipc` answers "Not ready to accept queries yet"** → save any `.qml` with a
  real change to force a reload. (`touch` isn't enough: Quickshell ignores files
  whose content is the same.)
- **An icon shows as "?"** → wrong name; the names are at
  [https://lucide.dev/icons](https://lucide.dev/icons) and `qs log -c legshell`
  says which one.
- **Notifications don't arrive** → another program is the server:
  `busctl --user status org.freedesktop.Notifications | grep Comm`.
