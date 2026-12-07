# LegShell: installing on a new computer

**LegShell**: bar, launcher, notifications, OSD, screenshots, lock screen, **login screen**,
password agent (polkit) and the other apps' colors, made with
[Quickshell](https://quickshell.org) for **Hyprland** — together with a Hyprland config (in Lua) ready for them. It can fully replace Noctalia (section 4.10).

Tested with: **CachyOS/Arch**, **Hyprland 0.57.2 (Lua config)**, **Quickshell 0.3.2**.

### Screenshots

| | |
|---|---|
| ![Launcher: Apps](docs/screenshots/launcher-apps.webp) | ![Launcher: Emojis](docs/screenshots/launcher-emoji.webp) |
| **Launcher**: tabs on top, list on the left, preview on the right (`Super+D`) | **Emojis** (`Super+.`) |
| ![Launcher: Hardware](docs/screenshots/launcher-hardware.webp) | ![Launcher: Settings](docs/screenshots/launcher-settings.webp) |
| **Hardware**: audio, brightness, network, Bluetooth, power (`Super+X`) | **Settings**: appearance, theme, wallpaper, language (`Super+Z`) |
| ![Launcher: Media](docs/screenshots/launcher-media.webp) | ![Window switcher](docs/screenshots/switcher.webp) |
| **Media**, with the visualizer (`Super+A`) | **Window switcher** around the cursor (`Super+Tab`) |
| ![Session menu](docs/screenshots/session.webp) | ![Volume OSD](docs/screenshots/osd.webp) |
| **Session menu** (`Super+Alt+C`) | Volume **OSD**, with the device |
| ![Lock screen](docs/screenshots/lock.webp) | ![Login screen](docs/screenshots/greeter.webp) |
| **Lock screen** (`Super+L`) | **Login screen** (greetd): session and power buttons |

(The screenshots are in `docs/screenshots/`.)

### Repository layout

```
legshell/                   cloned to ~/.local/share/legshell
  install.sh  update.sh  uninstall.sh  packages.txt
  shell/                    the shell (QML)       → linked at ~/.config/quickshell/legshell
  hypr/
    hyprland.lua            config entry point    → linked at ~/.config/hypr/hyprland.lua
    legshell/*.lua          LegShell defaults     → linked at ~/.config/hypr/legshell
      shell.lua             what the shell needs (its binds, submap, blur)
      integrate.lua         just shell.lua: for those who keep their own config
    user/*.lua              templates: copied ONCE to ~/.config/hypr/user (yours)
  greeter/                  login screen (greetd): install.sh, update.sh
  systemd/                  legshell.service (qs -c legshell), cliphist-images.service
  docs/                     how the code works: bar.md, launcher.md
  tools/                    migrate-old-layout.sh, gen-lucide-icons.py
```

How the bar and the launcher work inside (for working on the code): [docs/bar.md](docs/bar.md)
and [docs/launcher.md](docs/launcher.md).

The Hyprland config loads `user/variables.lua`, then all of
`legshell/*` and finally your `user/*` (which can change anything). The
`legshell/*` files are updated along with LegShell: don't edit them, override
them in `user/`. A `user/` file that doesn't exist is skipped.

### Quick install

```sh
gh repo clone Bernardo-Hack/quickshell ~/.local/share/legshell
~/.local/share/legshell/install.sh
```

`install.sh` does what sections 1 to 4 describe: installs the missing packages
(`packages.txt`; those not in your repositories go through `paru` or `yay`, if
present), creates the links, generates your `user/` files, installs and
enables the services and checks the config with Hyprland itself before
applying it. It only asks for `sudo` for packages and system services. It can
run again: whatever is already done is skipped, and your `user/` files are
never overwritten.

- **Full** (default): LegShell's Hyprland config. Your `~/.config/hypr` is
  copied to `~/.config/hypr.bak-<date>`; its other files (`hypridle.conf`,
  `xdph.conf`, scripts…) stay in place. The monitors (as they are right now)
  and the keyboard layout (`localectl`) go to `user/monitors.lua` and
  `user/inputs.lua`.
- **`--integrate`**: keeps your config (it must be `hyprland.lua`) and appends a
  `require("legshell.integrate")` at its end, which brings only the shell's
  binds, the launcher submap and the blur. At the end, it lists the keys that
  ended up with two binds (yours and LegShell's).

Options: `--dry-run` (shows what it would do, without changing anything),
`--yes` (accepts the default answers), `--no-packages`, `--greeter` (the login
screen too, section 4.7), `--no-start`. What it did is recorded in
`~/.local/state/legshell/install.env`.

```sh
~/.local/share/legshell/update.sh      # git pull (fast-forward only) + install.sh again + restarts the shell
~/.local/share/legshell/uninstall.sh   # undoes it: services, links, your ~/.config/hypr back
```

`uninstall.sh` keeps the packages, the repo folder and the shell's settings
(`--purge` deletes those too). LegShell's config, with your `user/` files, is
kept in `~/.config/hypr.legshell-<date>`.

**Coming from the old layout** (the repo in `~/.config/quickshell`, Hyprland in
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

## 1. Packages

(`install.sh` installs these from `packages.txt`.)

### Required

```sh
sudo pacman -S --needed quickshell hyprland uwsm xdg-desktop-portal-hyprland \
    pipewire pipewire-pulse wireplumber networkmanager polkit \
    wl-clipboard cliphist pavucontrol fd libnotify xdg-utils \
    noto-fonts noto-fonts-emoji ttf-fantasque-nerd \
    power-profiles-daemon upower ddcutil hyprsunset bluez bluez-utils \
    hypridle cava swash matugen adw-gtk-theme qt6ct qt6-imageformats
```

| Package | What for |
|---|---|
| `quickshell` | the shell itself (the `qs` command) |
| `hyprland` (≥ 0.57, **Lua** config) | workspaces, active window, launcher submap, auto-paste (`hyprctl eval`) |
| `uwsm` | the session; the launcher starts apps with `uwsm app --` (like the Hyprland binds) |
| `xdg-desktop-portal-hyprland` | Hyprland's portal (screen sharing, the apps' file picker) |
| `pipewire` + `pipewire-pulse` + `wireplumber` | volume, microphone mute, volume OSD, audio in the Hardware section; `pipewire-pulse` is what `pavucontrol` uses |
| `networkmanager` | network indicator, Network section (and the `nmtui` on click) |
| `polkit` | administrator password agent (the shell's password dialog) |
| `wl-clipboard` + `cliphist` | clipboard history (recorded by `cliphist.service`, section 3.1) and the "copy" of screenshots/emojis |
| `xdg-utils` | `xdg-open` (opening files and links) |
| a terminal | the launcher's terminal apps, the network's `nmtui`, `>` commands: uses whichever you have (section 8); `install.sh` only installs `kitty` if there is none |
| `pavucontrol` | right click on the volume |
| `noto-fonts` | text font (`Noto Sans Mono`) |
| `noto-fonts-emoji` | emojis (Emojis tab, notifications, window titles) |
| `ttf-fantasque-nerd` | mono font (`FantasqueSansM Nerd Font`) |
| `fd` | the launcher's file search (`/`) |
| `libnotify` | `notify-send` (end of the timer, testing notifications) |
| `power-profiles-daemon` | power profile (Power saver / Balanced / Performance) in System → Hardware → Power |
| `upower` | battery (laptops) in System → Hardware → Power |
| `ddcutil` | external monitor brightness in System → Hardware → Brightness (the package already installs the udev rule that opens up `/dev/i2c-*`) |
| `hyprsunset` | night light in System → Hardware → Brightness |
| `bluez` + `bluez-utils` | Bluetooth in System → Hardware (afterwards: `systemctl enable --now bluetooth`) |
| `hypridle` | lock / turn off the screens / suspend when idle (section 3.1) |
| `cava` | the visualizer bars in the Media tab |
| `swash` | editor that screenshots open in. Comes from the **CachyOS** repository; on plain Arch, from the AUR |
| `matugen` | colors generated from the wallpaper and the matugen style (System → Appearance; "Theme and colors" in section 6) |
| `adw-gtk-theme` + `qt6ct` | GTK/Qt apps following the theme colors (section 6) |
| `qt6-imageformats` | `.webp` wallpapers |

The shell **doesn't check** whether these packages are installed: it counts on
them. If one is missing, its feature simply doesn't work (no warning on screen).

**No need to install:** the **Lucide** icon font already ships in the folder
(`assets/fonts/lucide.ttf`). The Qt libraries the shell uses (`qt6-svg`,
`qt6-wayland`...) come as dependencies of `quickshell`.

### Optional

| Package | What for |
|---|---|
| `greetd` + `rsync` | login screen (section 6). The shell checks **once, at startup**, whether it is installed (`/var/lib/qs-greeter`) to send the theme there; after installing, reboot (`install.sh` already asks for that) |
| `python` + `npm` | only for updating Lucide (section 9) |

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

(Without git: copy the whole folder to `~/.local/share/legshell/` with `rsync`, a USB stick...) Then the links from "Repository layout".

- **Don't copy** `.qmlls.ini`: it is a link Quickshell generates itself (it
  points to `/run/user/...` and would be a broken link on the other machine).
  `.gitignore` already leaves it out.

---

## 3. Hyprland

LegShell already ships this ready in `hypr/legshell/` (see "Repository layout"): what the shell needs is in `legshell/shell.lua`, which `install.sh --integrate` hooks into an existing config. This section explains each part.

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
section 7), for example the volume and media keys:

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
hl.layer_rule({
  name = "legshell",
  match = { namespace = "^(quickshell|qs-(launcher|session|osd|notifications))$" },
  ignore_alpha = 0.28,   -- doesn't blur the launcher's dimming (alpha 0.15)
  blur = true,
  blur_popups = true,
})
```

The blur **strength** is Hyprland's global one (`decoration.blur.size` /
`passes`); with `size = 1` it is barely noticeable. After editing,
`hyprctl reload`.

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
shell generates: the "Other apps' colors" table (section 6). Pick the palette,
or the wallpaper's colors, in System → Appearance (`Super+Z`).

### 4.7 Login screen (optional)

Test, install and enable it, as in "Login screen (greetd)" in section 6, and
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

## 6. How to use

### Bar

Hover over any item to see a **floating tooltip** (right below it, or above it with the bar at the bottom): CPU/GPU/memory usage, the full window title, the long date, the running timer/stopwatch, the song and its time, how many notifications, the connection and the IP, the volume and the sound output, the apps using the microphone/camera/screen, the name of each tray icon and each workspace with how many windows it has. It shows up after half a second; moving to the neighboring item, it switches right away. It hides while a bar panel (calendar, clock, tray menu) is open.

| Item | Click | Right click | Other |
|---|---|---|---|
| CPU / GPU / RAM (start) | | | turns red past the limit |
| Workspaces | goes to the workspace | | scroll = next/previous |
| Active window | | | a long title scrolls with the mouse over it |
| Date · launcher icon · clock (center) | the date opens the month's **calendar** (`‹`/`›`, the mouse wheel or `←`/`→` change the month; clicking the month name or `Home` goes back to today; `Esc` closes); the icon opens/closes the launcher; the clock opens a panel with three pages (`Tab` or `1`/`2`/`3`): **Clock** (analog, the time, the long date, the time zone and the **weather** for the city picked in Settings → Weather: now + 3 days, from Open-Meteo, updated on open, at most every 15 min), **Timer** (shortcuts from 1 to 60 min, `−`/`+` or `↑/↓`/the wheel = ±1 min, a ring that empties; at the end a critical notification, which shows even in Do not disturb, and the alarm sound) and **Stopwatch** (with laps). `Space` starts/pauses, `r` resets, `l` marks a lap. The timer and the stopwatch keep running with the panel closed and show up in the bar's clock (and survive a shell reload). `Esc` or a click outside closes it | | |
| Privacy | the microphone opens `pavucontrol` on the Recording tab | | **red** icons only while the **microphone**, the **camera** or a **screen share** is in use, with the app's name when it can be known (a camera opened directly, as in Discord/Chrome, shows without a name) |
| Media | play/pause | next | the cover becomes a **record** that spins while playing (paused, it stops where it is), with the rim filling up as the song advances; the **name** and the time are in the tooltip; middle click = previous; scroll = forward (up) / back (down) 5 s; `Shift`+scroll = next / previous; hides with no player open |
| Tray | opens the app | the app's menu, in the shell's style (submenus open in place, with "‹" to go back; ↑↓ ⏎ → ← esc; long lists scroll) | middle click = secondary action; scroll = passed on to the app |
| Coffee | turns "Keep awake" off | | only shows while it is on (the PC doesn't lock, turn off the screens or suspend by itself) |
| Bell | opens the Notifications section | turns Do not disturb on/off | number = notifications in the history |
| Network | opens `nmtui` in the terminal | | red = no connection |
| Volume | mute | opens `pavucontrol` | scroll = ±5% |
| Power (end) | opens the session menu | | |

### Launcher (`Super+Space`)

Typing searches every section at once (**All**). There are 6 tabs:
**All**, **Apps**, **Paste** (Clipboard + Emojis), **Media** (players + app
volume), **Notifications** and **System** (Hardware + Settings). In a shared
tab, each part has a title in the list. **Shortcuts**, **Files** and the
**Calculator** have no tab: they show up in the All search, and a prefix
searches only one of them, with all results: `/report` = files only (up to 50),
`?volume` = shortcuts only (`?` alone lists them all).

**Quick commands**: `>` in front runs a command. `>htop` opens in a terminal
(which stays open after the command ends); `>!notify-send hi` runs without a
terminal, in the background. `⇧⏎` switches (terminal ↔ background). `>` alone
lists the last 30 commands to repeat; `⌦` removes one from the list. Only shows
with `>`, never mixed into a normal search.

| Key | Does |
|---|---|
| `Super+Space` / `D` / `V` / `.` / `A` / `N` / `X` / `Z` | All / Apps / Paste on Clipboard / Paste on Emojis / Media / Notifications / System on Hardware / System on Settings — the key is written on each tab (at the top; shared tabs show the 1st part's). In a shared tab, the key takes the cursor to its part (also with the launcher already open on the tab). Already on the tab (and the part), it closes |
| `Shift+←` / `Shift+→` | previous/next section (tab) |
| `↑` / `↓`, `Tab` / `Shift+Tab`, `Ctrl+K` / `Ctrl+J` | move the cursor (in the list, or on the page — see below) |
| `Enter` | the item's action (table below) |
| `Shift+Enter` | alternate action (table below) |
| `→` / `←` | in the Hardware and Settings sections: enter the category's page / go back to the list (see below) |
| `Delete` | deletes the item (clipboard), dismisses (notification) or forgets (Wi-Fi network / Bluetooth). With the cursor in the middle of the typed text, deletes the letter ahead |
| `Shift+Delete` **twice** (within 3 s) | deletes **everything** in the section: the whole clipboard history (except the **pinned** items) / all notifications. The 1st time the footer warns in red; `Esc` cancels |
| `Ctrl+P` | Clipboard: **pins** the item (or unpins a pinned one). Pinned items stay at the top of Paste, with a pin, stored separately (`~/.local/state/quickshell/by-shell/legshell/pins/`): neither "delete all" nor cliphist's limit removes them. `⌦` on a pinned item unpins it; the preview has a **Pin** / **Unpin** button |
| `Esc` | with the cursor on the page, goes back to the list; otherwise clears the search; with an empty search, closes |
| `Super+Space` | closes |

| Section | `Enter` | `Shift+Enter` |
|---|---|---|
| Apps | opens the app (the most used rise in the list) | (same as Enter) |
| Clipboard | **only copies** | copies **and pastes** into the previous window (`Ctrl+Shift+V` in terminals) |
| Emojis | **pastes** the emoji into the previous window | only copies |
| Notifications | opens (the app's default action) and dismisses | (same as Enter) |
| Media | play/pause; **the launcher stays open** | next track |
| Hardware / Settings | in the list: enters the page; on the page: uses the control under the cursor (below); **the launcher stays open** | Hardware, audio: mute/unmute; Settings, options: goes back one |
| Shortcuts | nothing (it is for reference; the launcher stays open) | |
| Files | opens with the default app | opens the folder it is in |
| Calculator | copies the result | pastes the result into the previous window |

**Calculator**: typing a calculation in **All** shows the result at the top (no
tab of its own): `12*7+3`, `2^10`, `1,5 + 2`, `7 x 8`, `10 ÷ 4`, `15% of 80`,
`100 + 10%` (adds 10% of 100), `sqrt(2)` / `raiz 9`, `sin cos tan log ln abs`,
`pi`, `2(3+1)`. The result comes out in the language's format (`1,234.5`); what
gets copied has no thousands separator (`1234.5`). It also **converts units**
(offline): `10 km in mi`, `30 °C to F`, `2 GB to MB`, `1 GiB to MB`,
`90 min to h`, `1.5 kg in lb`, `100 km/h to mph`, `1 acre to m2` — length,
mass, time, data, speed, volume, area and temperature (`in`, `to`, `em` or
`para`; results with up to 4 decimals). Portuguese words work too (`15% de 80`).

**Files**: files and folders in the home folder by name (with `fd`, from 2
letters; several words = in that order in the name). Hidden ones (`~/.config`...)
and whatever a `.gitignore` leaves out don't show up. In **All** it shows the 3
best; with `/` in front (`/report`), files only, up to 50. The preview shows the
image (if it is one), the folder, the size and the date.

**Shortcuts**: Hyprland's binds, read from `~/.config/hypr/legshell/binds.lua`,
`~/.config/hypr/legshell/shell.lua` and `~/.config/hypr/user/binds.lua` (and the
names from `variables.lua`), with what each one does and the group from the
comment above it in the file. Search by key (`super tab`), action (`volume`) or
group; in All the 3 best show up, with `?` in front all of them (`?` alone = the
whole list). It updates by itself when the file changes. (`hyprctl binds` won't
do: with the Lua config it doesn't say what each bind runs.)

In the Clipboard section, the **Clear history** button (at the bottom of the
preview) deletes everything; since there is no undo, it asks for a second click
within 3 seconds.

There is **a single cursor**: it is in the list **or** on a page control, never
both (the list item whose page has the cursor gets a colored name). The mouse
moves that same cursor: hovering an item or a control takes the cursor to it.
When the launcher opens, the **mouse pointer is hidden** (and doesn't move the
cursor) until you move the mouse.

The mouse works too: clicking an item = `Enter`, `Shift`+click = `Shift+Enter`,
clicking outside closes. In the Notifications section, the preview has the
**Do not disturb** and **Clear all** buttons, besides the app's action buttons.

#### System → Hardware (`Super+X`)

Quick hardware settings, like Noctalia's panel. **On the left**, the categories
(Audio, Brightness, Network, Bluetooth, Power); **on the right**, the category's
page with all its controls. In **All** the section only shows up when you type
(e.g. "volume", "brightness", "cable", "headset", or a device's name).

| Key | Does |
|---|---|
| `↑` / `↓` | in the list: picks the category; on the page: picks the control (it gets highlighted), in reading order (side-by-side ones: the left one, then the right one) |
| `→` or `Enter` | enters the category's page (the cursor goes to the control) |
| `←` / `→` (on the page) | on a **choice** (buttons like Palette / Wallpaper, Dark / Light, the power profile tiles): moves the **option cursor** (a light outline), **without applying** — past the edge, it moves to the neighboring choice. On a slider / time: adjusts directly (volume ±5%, brightness ±10%…). On a select or a control that doesn't adjust (and on the 1st option with nothing to its left), `←` goes back to the list |
| `Esc` (on the page) | goes back to the list |
| `Enter` (on the page) | uses the control; on a choice, **applies the option under the cursor**; on a select, opens the list; **the launcher stays open** |
| `Shift+Enter` | audio device: mute/unmute |
| `Delete` | forgets the Wi-Fi network / the Bluetooth device |

| Page | What it has | `Enter` on the control |
|---|---|---|
| **Audio** | **all** outputs and inputs, each with a slider and mute; the default one marked "in use". (Each app's volume is in the **Media** tab) | makes it the default (or the **Use** button) |
| **Brightness** | one slider per monitor + 0/25/50/75/100% buttons; **night light**: mode, temperature and schedule | night light: Off → On → Automatic |
| **Network** | live download/upload, 60 s graph, IP, link speed; connections | Cable: opens `nmtui`. Wi-Fi (if there is a card): on/off, connect/disconnect; a new protected network opens `nmtui-connect` to type the password |
| **Bluetooth** | on/off, scan, paired devices (and new ones, during a scan) | on/off; connect/disconnect; new = pair (and mark as trusted) |
| **Power** | power profile (Power saver / Balanced / Performance, from `power-profiles-daemon`), warnings when performance is reduced (temperature) or an app holds a profile; on a laptop, the battery (%, charging, time left); **When idle**: lock after / turn off the screens after / suspend after (Never or minutes) and **Keep awake** (ignores those times until turned off or the shell restarts; not saved) | next profile / next option (`←/→` too) |

Everything works with the mouse too: clicking a row selects it, sliders drag (or
scroll with the wheel), and there are trash buttons to forget.

**Night light** (through `hyprsunset`): makes the screen warmer. **On** =
always; **Automatic** = only during the schedule (default 18:30 → 06:30, it can
cross midnight; `←/→` or `−`/`+` change it in 15 min steps). The temperature
goes from 2500 K (very warm) to 6000 K (almost normal), `←/→` changes 250 K. It
is saved in `~/.local/state/quickshell/by-shell/legshell/nightlight.json`.

The Bluetooth device and Wi-Fi network scans only run **while the launcher is
open**. Brightness goes over the video cable (DDC/CI), so the monitor takes a
moment to apply it.

#### System → Settings (`Super+Z`)

The settings **of the shell itself** (the Hardware section is the computer's).
Same workings: categories on the left, page on the right, same keys.

| Page | What it has | `Enter` on the control |
|---|---|---|
| **Appearance** | **Colors**: color source (Palette / Wallpaper), mode (Dark / Light / **Automatic**: light by day and dark by night — **The day (sun)**: from sunrise to sunset in the Weather city, computed by the shell itself, offline; with no city, or **Fixed hours**: "Light from" / "Dark from", `−/+` or `←/→` in 15 min steps; picking Dark or Light by hand turns automatic off), **matugen style** (only with Wallpaper: a select — `⏎` or a click opens the list of the 9 styles, each with the colors it would give the current wallpaper, background + 3 accents as in the palettes, and the button shows the ones of the style in use; generated when the page opens, ~1 s the first time, and cached per wallpaper). Then, **rounded corners**: slider from 0 to 24 px + Square / Default (12) / Very round, with samples. Everything follows: bar, launcher, buttons, pills (at 0 everything is square). **Transparency** of the background of the bar, launcher, session menu, OSD and notifications: from 0% (solid) to 70%, with Solid / 15 / 30 / 50% shortcuts. At the end, the list of **palettes** with color samples | options: next (`←/→` too); corners ±2 px and transparency ±5% with `←/→`; palette: starts using it |
| **Bar** | each monitor has **its own** bar. **Monitor**: with more than one, **Editing** picks the monitor the page edits (by output name, `DP-3`, `HDMI-A-1`; the focused one shows as "(current)") — everything below applies only to it: **Bar on this monitor** turns the bar on/off (`⏎` or a click), **Position** top or bottom (at the bottom, the calendar, the clock and the tray menu open upward). **Widgets**: the three sections (Left, Center, Right) with the widgets in order, as chips — **drag** one to change the order or take it to another section (a line shows where it will land); **click** (or `⏎`) turns it on/off (off is dimmed, and isn't even created on the bar). With the keyboard: `⇧⏎` picks the chip up, `←/→` move it (past the end, it goes to the neighboring section), `↑/↓` switch sections, `⏎` drops it. Small icons side by side (keep awake, notifications, network, volume) share a capsule. **Restore the default order** shows up when the order was changed; **Use these widgets on the other monitors** copies the order and the on/off state. A new monitor starts with the default bar: Left: system usage, workspaces, active window · Center: date, launcher, clock · Right: privacy, media, tray, keep awake, notifications, network, volume, power. Also over IPC: `qs -c legshell ipc call preferences setBarShown DP-3 false`, `setBarPosition DP-3 bottom`, `setBarWidget DP-3 tray false`, `moveBarWidget DP-3 clock left 0`, `resetBarLayout DP-3` (`setPosition bar bottom` changes the default for monitors without their own position) | options: `⏎` applies; on the chips, `⏎` turns on/off and `⇧⏎` picks up/drops |
| **Position** | where the panels go, each in a select (`⏎` opens the list): **notifications** in one of the corners or at the center of the top/bottom edge (they slide in from the nearest side); **volume/brightness indicator** (OSD) at the top, middle or bottom. Notifications and OSD also have **Custom…**: opens the editor over the monitor, with a preview of the panel to **drag** (snaps to the center and the edges; `⇧` while dragging = no snapping; clicking the screen moves the preview there) and a **floating toolbar** with **X/Y** (in px from the monitor's top-left corner; `↑/↓` in the field = ±1, `⇧` ±10), Center, Cancel and Save. In the editor: `←↑↓→` moves 1 px (`⇧` 10), `⏎` saves, `esc` cancels. If it doesn't fit (smaller monitor, several notifications), the panel is pushed inside the screen. **Launcher**: **fixed** size (it doesn't grow or shrink with the content; the list and the preview scroll inside) and position at the center, at the top or custom. **Size and position…** opens the same editor with the launcher's preview, which can also be **resized** from the right/bottom edges and the corner (or `Alt+←↑↓→`), with **W/H** fields in the toolbar and **Default size**. The **line between the list and the preview** can also be dragged (or the **List %** field): how much of the width goes to the list, from 25% to 75% (default 40%; **Default size** resets it too). Left centered, it is saved as "centered" (stays centered on another monitor) | — (`←/→`: previous/next option) |
| **Wallpaper** | the images in the folder (default `/usr/share/wallpapers`, up to 3 levels deep), with thumbnails | uses the image (if the colors come from the wallpaper, they follow) |
| **Font** | the text **size** (slider from 10 to 16 px + Small / Default (12) / Large: the bar, the launcher's rows and tabs and the buttons grow along) and the **font** of the bar's and panels' text: the default (`Noto Sans Mono`) and the installed fonts, each written in itself. Noto's variants for other scripts and icon-only fonts are left out. The icons (Lucide) don't change | uses the font (`←/→` on the size: ±1 px) |
| **Weather** | the city for the clock panel's weather: **Search** (`⏎` edits the field, `⏎` again searches Open-Meteo) lists the cities with that name (state and country), `⏎` picks one; the chosen one shows below (`⏎` removes it). **Unit**: °C / °F. Only the searched name and the city's coordinates leave the computer; no account or key needed | uses the option |
| **Applications** | **Terminal**: a select with Automatic (`$TERMINAL`, otherwise the first one installed) and the installed terminals; used by terminal apps, by `nmtui` (Wi-Fi) and by `>` commands. It also says whether apps are started through `uwsm` | `⏎` opens the list |
| **Language & time** | **Language**: Português (Brasil) / English (with no saved choice, follows the system language, `$LANG`), the whole UI switches right away. **Date & time** (the computer's clock, through `timedatectl`): the current time and time zone and whether it synced; **Set the clock** automatically (over the internet, NTP) or manually (manual shows **Set**: a field, `⏎` edits, `DD/MM/YYYY hh:mm` or just `hh:mm` = today, `⏎` applies); **Region** + **Time zone** (two selects: the region picks the cities in the list); **Motherboard clock** in UTC or local time (local time only with Windows on the same PC). These changes ask for the administrator password (the polkit dialog, which takes the launcher's keyboard while open); that's why `←/→` don't touch them, only `⏎` or a click | uses the language / the option |

They are saved in `~/.local/state/quickshell/by-shell/legshell/preferences.json`
(language, corners, transparency, font and size, wallpaper folder) and
`theme.json` (colors and wallpaper).

**Animations:** they use the **same speed curve as Hyprland's windows**. The
theme asks Hyprland (`hyprctl animations -j`) which bezier curve the `global`
animation uses and applies it to every shell animation (it is the same curve:
QML's `Easing.BezierSpline` uses the same two control points). Change the curve
(in `hypr/legshell/animations.lua`, or in yours in `user/`) and the shell
follows when Hyprland reloads. `spring` curves have no exact equivalent: the
bezier one applies. The log says which one is in use
(`journalctl --user -u legshell | grep "animation curve"`). For new code:
`Anim` / `ColorAnim` (in `components/`) instead of `NumberAnimation` /
`ColorAnimation`.

**Opening and closing panels** (launcher, session menu, window switcher, OSD,
polkit, menus): they all **open** the same way, through
`components/PanelEnter.qml` (they appear growing from 97% while fading in). The
values are in `Theme.anim` (`theme/Theme.qml`): `enterScale` and `enter`
(duration); menus use `fast`. To **close**, the window simply goes away and
**Hyprland** fades the layer (with the blur along), at the speed of `global`
in `animations.lua` (3 = 300 ms). The shell reads that speed in
`Theme.anim.exit`, used where it has to draw the exit itself: a notification
leaving while others stay on screen.

**Reusable parts** (in new code, use these instead of repeating):

- Folders: `components/` only has parts used by **more than one** part of the
  shell (bar, launcher, panels). Those only the bar uses are in `bar/`:
  `bar/parts/` (`BarItem`, `Capsule`, `BarTip`, `MarqueeText`) and `bar/popups/`
  (`BarPopup`, `CalendarPopup`, `ClockPopup`); the widgets in `bar/widgets/`.
  A new subfolder becomes a module (`qs.bar.parts`) and only works once
  imported (`import qs.bar.parts`) in some file.
- `components/AnchoredPopup.qml`: a card attached to an item (anchor, click
  outside closes, entry animation, keys). Built on it: `bar/popups/BarPopup.qml`
  (the bar's panels: calendar, clock — the card animates its size) and
  `PopupMenu` (menus).
- `bar/parts/Capsule.qml` with `clickable: true` + `onClicked`: a bar capsule
  that changes color on hover. `bar/parts/BarTip.qml`: a bar item's floating
  tooltip (the state lives in `services/Tooltip.qml`).
- `config/JsonStore.qml`: a JSON state/config file (saves once per change,
  ignores its own write, creates the file the 1st time).
- `config/TimeUtil.js`: `pad2`, `formatMinutes`, `stepMinutes`, `inRange`,
  `utcOffset`, `duration`, `capitalize`.
- `Time.date` (changes every second, only for what shows seconds), `Time.minute`
  and `Time.minutes` (minutes since midnight) for hh:mm, dates, "X min ago" and
  schedules — and for periodic reads, `Connections { target: Time }` instead of
  a `Timer` of your own.
- `Screens.focused`: the focused monitor. `Theme.panels`: panel sizes and
  margins that the position editor also uses.
- Launcher page: each row type is a file in `launcher/rows/` (`RowHeader` =
  icon + title, `LevelControl` = slider + %), registered at the end of
  `launcher/PagePreview.qml`.

**Translations:** the Portuguese text is the key itself (`I18n.t("Desligada")`),
and the English is in `config/I18n.qml`. A text missing from the dictionary
only shows in Portuguese. A new language = an entry in `languages` + a
dictionary like the `en` one.

#### Media (`Super+A`)

On the left, the open players (Spotify, Firefox, mpv… anything that speaks
MPRIS), with the cover and the track; on the right, what is playing: cover,
title / artist / album, **progress** (drag it to jump elsewhere), shuffle /
previous / play-pause / next / repeat (off → list → track) buttons, a
**visualizer** (spectrum bars, bass on the left and treble on the right) and the
player's own volume, when it has one.

In the list, below the players, **App volume**: each app playing sound right
now (Spotify, Firefox, Discord, a game… player or not), with its icon and
volume. Selected, `←/→` changes ±5% and `⏎` mutes/unmutes; the preview shows a
big slider and the mute. It sits on top of the output volume (100% = the system
volume). `Super+A` with the cursor there closes the launcher, as with the
players.

The visualizer uses `cava` (`assets/cava.conf`: 48 bars, 60 fps, PipeWire
input). It only runs **with the Media tab open and something playing**; paused,
switched tabs or closed the launcher, cava stops.

| Key | Does |
|---|---|
| `Enter` / `Shift+Enter` | play-pause / next track |
| `←` / `→` | back / forward 10 s |
| `Shift+↑` / `Shift+↓` | previous / next track |

### Session menu (power button or `Super+Alt+C`)

| Key | Does |
|---|---|
| `1` … `5` | Lock, Log out, Suspend, Reboot, Shut down |
| `←` / `→` (or `H` / `L`, `Tab`) | navigate |
| `Enter` / `Space` | confirm |
| `Esc` | cancels the countdown; with no countdown, closes |

**Suspend**, **Reboot** and **Shut down** wait 3s with a progress bar. Picking
the same action again (or `Esc`) cancels.

### Notifications

- **Popups** show up in the bottom-left corner of the focused monitor (elsewhere:
  Settings → Position) and go away after ~5s (or the time the app asks for).
  With the **mouse over** them, the time pauses.
- **Clicking** the popup runs the app's default action (e.g. opening the
  conversation). The app's action buttons show below the text.
- **Critical** ones (e.g. battery running out) don't go away by themselves.
- **Do not disturb**: only critical ones become popups. The rest go straight to
  the history (the bell and the Notifications section).
- In the launcher's **Notifications section**, a button above the list
  **groups** the history; each click (or `Ctrl+G`) moves to the next mode:
  None → **Time** (every 15 min up to 1 h, hourly up to 6 h, then today,
  yesterday, this week, older) → **App** (one group per application, the most
  recent first). The choice is saved. On the All tab, no groups: the 3 most
  recent.

### OSD

Shows up at the bottom center of the focused screen (or at the top / middle:
Settings → Position) when the **volume**, the **microphone mute**, **Caps Lock**
or **Num Lock** change, and with **media**: play (▶ Playing), pause
(⏸ Paused), stop (⏹ Stopped) and song change (the song's name, with the artist
above). The volume also shows the device's name.

### Window switcher (`Super+Tab`)

Shows **all windows** (from all workspaces, special ones included) **in a circle
around the cursor**: the app's icon with the title below, from the most recently
used (at the top) going clockwise. In the center, under the cursor, the full
title and the workspace of the selected one. It already starts on the
**previous** window. Near the screen edge, the circle is pushed to fit.

| Key | Does |
|---|---|
| `Super+Tab` (holding `Super`, each `Tab` advances) | opens / next window |
| `Super+Shift+Tab` | previous window |
| moving the mouse toward an icon | selects it (like a radial menu) |
| releasing `Super`, `Enter` or clicking | goes to the window (switching workspace if needed) |
| `Esc` / right click | cancels |

To go to the window, the shell uses Hyprland's own focus
(`hl.dsp.focus({ window = "address:…" })`), right after the switcher closes.

### Locking the screen (`Super+L`)

The shell's own lock screen, through Wayland's lock protocol
(`ext-session-lock`): Hyprland shows nothing but it until unlocked. On each
monitor: the blurred and darkened wallpaper, the time, the date, the user and
the password field (what is typed applies to all monitors). The password is
checked by **PAM** (`/etc/pam.d/login`, the same as the terminal login).
`Enter` checks, `Esc` clears the field. It warns about a wrong password and Caps
Lock being on.

It **appears** fading in over the desktop and, with the right password,
**disappears** fading out (revealing the windows) before releasing the lock.
For that, Hyprland must keep drawing the desktop under the lock:

```lua
-- misc.lua
misc = { session_lock_xray = true }
```

While locked nothing shows through, because the lock screen is opaque. Without
that option, the transition fades to black.

**Before trusting it, test your password in the preview:**
`qs -c legshell ipc call lock preview` opens the same screen in a regular
window, **without locking**: the password is really checked ("Correct
password" in the OSD) and `Esc` closes it.

The session menu (Lock, Suspend) uses the same screen, and so does the **idle
lock** (System → Hardware → Power → When idle; default: locks after 10 min and
turns the screens off after 15 min). That one goes through `hypridle`:
`loginctl lock-session` → its `lock_cmd` → `qs -c legshell ipc call lock lock`;
so any program that locks "through systemd" also opens this screen. Before
suspending, it waits for the lock screen to show up (`inhibit_sleep = 3`). Video
playing in the browser (and other apps that ask "don't turn off the screen")
hold off the lock and the screens turning off. If the shell reloads or restarts
with the screen locked, it comes back locked (the file
`$XDG_RUNTIME_DIR/qs-locked` exists while locked).

> **If the shell hangs with the screen locked**, Hyprland shows an error screen
> and keeps everything locked. With `misc.allow_session_lock_restore = true` in
> Hyprland, just go to a terminal (`Ctrl+Alt+F3`), log in and run
> `systemctl --user restart legshell`: the shell comes back and takes over the
> lock again.

### Administrator password (polkit)

When an app asks for administrator permission (mounting a disk, `pkexec`,
changing a system setting), the shell shows a password dialog in the middle of
the screen, in the same style as the lock screen. `Enter` authenticates, `Esc`
refuses. To test: `pkexec true`.

Only one agent per session: if another one is already registered (Noctalia's,
for example), this shell's can't register and the log warns *"An authentication
agent already exists"*.

### Login screen (greetd)

The same screen as the lock, serving as the login screen. It also has the user
(editable: click it or `Shift+Tab`), the session to start (click to change it;
it remembers the last one) and the reboot and shut down buttons. It keeps your
look: colors, wallpaper, corners, font, text size and language are copied by
themselves to `/var/lib/qs-greeter`, because the `greeter` user can't read your
home. (A font installed only in your home, in `~/.local/share/fonts`, doesn't
make it there: the login screen uses the default one.)

How it works: `greetd` runs `greeter/session.sh` as the `greeter` user. It
starts a minimal Hyprland (`greeter/hyprland.lua`, with a copy of your
`monitors.lua`), which runs `greeter.qml`. With the right password, it fades out
and starts the chosen session (`/usr/share/wayland-sessions`).

**Test first, without installing anything** (it really checks the password,
starts nothing; `Esc` closes):

```sh
qs -p ~/.config/quickshell/legshell/greeter.qml
```

**Install** (needs `greetd` to already be the login manager):

```sh
sudo ~/.local/share/legshell/greeter/install.sh          # creates /var/lib/qs-greeter
~/.local/share/legshell/greeter/update.sh                # copies the shell there (no sudo)
sudo ~/.local/share/legshell/greeter/install.sh enable   # greetd starts using it
```

greetd only reads its config when it starts, so it takes effect after
**rebooting the PC**. Logging out isn't enough: it reopens the old login
screen, which is in memory. **Don't restart `greetd` from inside the graphical
session**: that kills it. After changing the shell's code, run `update.sh`
again so the login screen gets the changes. The look doesn't need that.

**If the login screen doesn't open**: `Ctrl+Alt+F2`, log in on the terminal and
run

```sh
sudo ~/.local/share/legshell/greeter/install.sh disable && sudo systemctl restart greetd
```

`disable` restores the `/etc/greetd/config.toml` that was there before. The
login screen's logs are in `journalctl -t qs-greeter`.

### Screenshots (`Print`)

Taken by the shell itself (no Noctalia, grim or slurp). When you press `Print`,
the screens **freeze** (open menus and tooltips end up in the shot) and darken:

| Action | Captures |
|---|---|
| drag | the region |
| click | the window under the cursor (or the whole screen, if there is none) |
| `Enter` | the whole screen |
| `Esc` / right click | cancels |

On release, the image opens in **swash** (to annotate and save/copy from there).
With `Shift` held, it only goes to the clipboard. In Hyprland:
`hl.bind("Print", hl.dsp.exec_cmd("qs -c legshell ipc call screenshot region"))`.

### Wallpaper

Drawn by the shell itself (no `hyprpaper`/`swww`): one window per monitor, on
the background layer, covering the whole screen (behind the bar too). The image
is cropped to fill the screen and decoded at the monitor's size. Changing it
does a ~0.7 s *fade*.

The image is the **same** one the dynamic theme uses (it lives in `theme.json`),
so wallpaper and colors never get out of step:

- `qs -c legshell ipc call wallpaper set <path>`: changes **only** the image. If
  the color source is the wallpaper, the colors follow; if it is a palette, the
  palette stays.
- `qs -c legshell ipc call theme setSource wallpaper`: switches the colors to
  the current image.

With no image at all, the background is the theme's `surface` color. If the
shell restarts (or crashes), the background disappears for ~1 s until it comes
back.

### Theme and colors

The colors come from **one of two sources**, and you can switch at any time:

- **Palette** (manual choice): a file in `theme/palettes/`. 27 ship with it
  (Noctalia's; the default is `Limine Splash`). To make your own, copy one of
  those JSON files, rename it and edit the colors; it shows up in the list by
  itself.
- **Wallpaper** (dynamic): `matugen` generates the colors from an image
  (Material You). While it generates (or if `matugen` fails), the palette stays
  in effect.

On top of either one, you can **force a specific color** by hand
(`qs -c legshell ipc call theme setColor primary "#ff5555"`).

Everything changes **live** and is saved in
`~/.local/state/quickshell/by-shell/legshell/theme.json`, which can also be edited
by hand (the shell notices when the file is saved). The commands are in
section 7.

Color names: `primary`, `secondary`, `tertiary`, `error`, `surface`,
`surfaceVariant`, `outline`, `shadow`, `hover` and the `...Text` versions (the
color of text/icons **on top of** that color, e.g. `primaryText`).

### Other apps' colors

Whenever the theme changes (palette, wallpaper, dark/light, forced color), the
shell rewrites the other apps' color files:

| App | File | For it to use |
|---|---|---|
| GTK 3 / 4 (with the `adw-gtk3` theme, from the `adw-gtk-theme` package) | `~/.config/gtk-3.0/quickshell.css`, `gtk-4.0/quickshell.css` | `@import url("quickshell.css");` in each folder's `gtk.css` |
| kitty | `~/.config/kitty/themes/quickshell.conf` | `include themes/quickshell.conf` in `kitty.conf` |
| alacritty | `~/.config/alacritty/themes/quickshell.toml` | `import = ["~/.config/alacritty/themes/quickshell.toml"]` |
| btop | `~/.config/btop/themes/quickshell.theme` | `color_theme = "quickshell"` in `btop.conf` |
| Qt (qt6ct) | `~/.config/qt6ct/colors/quickshell.conf` | `color_scheme_path=` and `custom_palette=true` in `qt6ct.conf` |
| KDE apps | `~/.local/share/color-schemes/quickshell.colors` | the shell already puts the colors in `kdeglobals` |

kitty and alacritty switch right away; the others, when the app is reopened.
Dark/light also goes to `gsettings` (`color-scheme` and `gtk-theme`), which
browsers and GTK apps follow. The 16 terminal colors come from the palette (the
palettes bring their own); with the wallpaper, they are red, green, yellow,
blue etc. pulled a little toward the theme's hue. The templates are in
`theme/AppTemplates.js`.

---

## 7. IPC commands (for binds)

With LegShell, always with `-c legshell` (its config isn't Quickshell's
"default" one). Format: `qs -c legshell ipc call <target> <function> [values]`.
The full list, straight from the running shell: `qs -c legshell ipc show`.

**Conventions** (apply to every target):

- panels: `toggle` / `open` / `close`;
- a target with **one** main value: `set` / `get` (and `up` / `down`, `toggle<Name>`);
- a target with **several** settings: `set<Name>` / `toggle<Name>` / `reset<Name>` / `list<Name>` / `get`;
- functions that take a value answer `ok` or say what is wrong.

| Target | Function | Does |
|---|---|---|
| `launcher` | `toggle` / `open` / `close` | opens/closes the launcher (All section) |
| | `toggleSection <section>` | opens on a section; if already open **on it**, closes (it is what the tab keys call) |
| | `openSection <section>` | only opens on a section. Sections: `all`, `apps`, `clipboard`, `emoji`, `notifications`, `hardware`, `settings`, `media` (`clipboard`/`emoji` open the Paste tab, `hardware`/`settings` the System tab, each on its own part) |
| `clipboard` | `remove <id>` | deletes an item from the history (the id comes from `list`) |
| | `clear` | deletes **the whole** history (`cliphist wipe`, no undo) |
| | `list` | `id` and preview of each item, newest to oldest |
| `notifications` | `toggleDnd` | turns Do not disturb on/off |
| | `clear` | clears the history |
| `session` | `toggle` / `open` / `close` | session menu |
| `lock` | `lock` | locks the screen (`Super+L`). There is no "unlock": only the password unlocks |
| | `preview` / `closePreview` | the lock screen in a regular window, without locking (the password is checked) |
| | `get` | `locked` / `preview` / `unlocked` |
| `windows` | `next` / `previous` | opens the window switcher / moves through it (`Super+Tab` / `Super+Shift+Tab`) |
| | `confirm` / `close` | goes to the selected window / closes without switching |
| `screenshot` | `region` | screenshot: pick region / window / screen (the `Print` key) |
| | `screen` | screenshot of the focused screen, directly (opens in swash) |
| | `cancel` | closes the screenshot selection |
| `wallpaper` | `set <path>` | changes the image (absolute or `~/...`); the color source doesn't change |
| | `get` | current path |
| `theme` | `setSource palette` / `wallpaper` | where the colors come from |
| | `setPalette "<name>"` | uses a palette from `theme/palettes/` (and the source becomes palette) |
| | `listPalettes` | lists the palettes |
| | `setMode dark` / `light`, `toggleMode` | dark / light / toggle |
| | `setScheme <style>` | matugen style: `tonal-spot` (default), `content`, `vibrant`, `expressive`, `fidelity`, `fruit-salad`, `monochrome`, `neutral`, `rainbow` |
| | `setColor <color> "#rrggbb"` | forces a color by hand, on top of the source |
| | `resetColor <color>` / `resetColors` | removes one / all forced colors |
| | `regenerate` | runs matugen again (e.g. the image changed but kept its name) |
| | `get` | config, errors and the colors in use (JSON) |
| `preferences` | `setLanguage pt` / `en` | language |
| | `setRadius <0-24>` | rounded corners, in px |
| | `setTransparency <0-70>` | transparency of the bar and the panels, in % |
| | `setFont "<name>"` / `resetFont` | font of the bar and the panels / back to the default (`Noto Sans Mono`) |
| | `listFonts` | offered fonts (`*` is the one in use) |
| | `setFontSize <10-16>` | text size, in px (small and large follow, ±2) |
| | `setWallpaperDir <folder>` | folder the Wallpaper page lists |
| | `setPosition <panel> <place>` | `bar` top/bottom · `notifications` top-left, top-center, top-right, bottom-left, bottom-center, bottom-right, custom · `osd` top/center/bottom/custom · `launcher` center/top/custom (`custom` = the saved place) |
| | `setCustomPosition <panel> <x> <y>` | `notifications`/`osd`/`launcher` with the top-left corner at x, y (px on the monitor) |
| | `setLauncherSize <width> <height>` | the launcher's fixed size in px (`0 0` = the default, which follows the text size) |
| | `setLauncherList <25-75>` | how much of the launcher's width goes to the list, in % (the preview gets the rest; default 40) |
| | `setBarShown` / `setBarPosition` / `setBarWidget` / `moveBarWidget` / `resetBarLayout` | the bar per monitor (see Settings → Bar in section 6) |
| | `get` | current preferences |
| `volume` | `set <0-100>` | volume of the output in use |
| | `up` / `down` | ±5% (for the volume keys) |
| | `toggleMute` | mute/unmute |
| | `get` | volume and device |
| `mic` | `set` / `up` / `down` / `toggleMute` / `get` | the same, for the microphone in use |
| `audio` | `listOutputs` / `listInputs` | devices (`*` is the one in use), with the id |
| | `setOutput "<name or id>"` / `setInput ...` | changes the device in use (part of the name is enough: `echo`) |
| | `get` | output and input in use, with volume |
| `media` | `toggle` / `play` / `pause` | play/pause the current player (the one playing, otherwise the last one that played) |
| | `next` / `previous` | next / previous |
| | `listPlayers` / `get` | open players (`*` is the current one) / what is playing |
| `keyboard` | `refresh` | reads the Caps/Num Lock LEDs now (bound to the keys in `shell.lua`) |
| `placement` | `edit notifications` / `edit osd` / `edit launcher` | opens the position (and size, for the launcher) editor for that panel |
| | `cancel` | closes the editor without saving |
| `powerprofile` | `set power-saver` / `balanced` / `performance` | power profile |
| | `up` / `down` | next / previous profile (stops at the ends) |
| | `get` | current profile (and whether performance is being reduced) |
| `idle` | `setLock <min>` / `setScreenOff <min>` / `setSuspend <min>` | idle time until locking / turning the screens off / suspending (`0` = never) |
| | `toggleKeepAwake` | turns "Keep awake" on/off |
| | `get` | the times and whether it is keeping awake |
| `brightness` | `set <0-100>` | brightness of all monitors |
| | `up` / `down` | ±10% on all, with OSD (for the brightness keys) |
| | `get` | each monitor's brightness |
| `nightlight` | `setMode on` / `off` / `auto` | on / off / automatic (by schedule) |
| | `toggle` | turns on if off, off if on (for a bind) |
| | `setTemperature <2500-6000>` | temperature, in K |
| | `get` | mode, whether it is active, temperature and schedule |
| `appthemes` | `apply` | rewrites the other apps' color files now |

---

## 8. What depends on the hardware / this machine

It works without changing anything, but it is worth knowing what may not show
up:

| Feature | Depends on | Without it |
|---|---|---|
| GPU usage (bar) | an **Intel** GPU (`i915` or `xe` driver) | the indicator hides itself |
| CPU temperature (`services/SysInfo.qml`) | the `coretemp` (Intel), `k10temp`/`zenpower` (AMD) sensor | stays at 0 |
| Caps/Num Lock OSD | keyboard LEDs in `/sys/class/leds/*::capslock` | doesn't show up |
| Camera indicator (bar) | a regular USB webcam (`uvcvideo` driver) | the camera icon doesn't show up (microphone and screen still do) |
| Brightness (Hardware, `brightness` IPC) | an **external** monitor with DDC/CI on (in the monitor's menu) + `ddcutil` | the brightness items don't show up; a laptop screen (`/sys/class/backlight`) is **not yet** supported |
| Night light (Hardware, `nightlight` IPC) | `hyprsunset` (Hyprland), a required package | — |
| Bluetooth (Hardware) | an adapter + `bluetooth.service` running | shows "No adapter" |
| Wi-Fi (Hardware) | a Wi-Fi card managed by NetworkManager | the Wi-Fi items don't show up |
| Terminal apps, `nmtui`, `>` commands | a terminal: the one picked in Settings → Applications, otherwise `$TERMINAL`, otherwise the first one installed (kitty, alacritty, foot, ghostty, wezterm, konsole, gnome-terminal, xterm, xdg-terminal-exec) | with none, tries `kitty` |
| Starting apps through systemd | `uwsm` (each app in its own scope, as in the binds) | apps start directly (Settings → Applications shows which applies) |

Monitors are **not** hardcoded: the bar shows up on every screen and the panels
open on the focused monitor.

---

## 9. Data that doesn't come along (optional)

| What | Where | Copy it? |
|---|---|---|
| App usage counts (launcher order) | `~/.local/state/quickshell/by-shell/legshell/launcher.json` | optional |
| Language, corners and wallpaper folder | `~/.local/state/quickshell/by-shell/legshell/preferences.json` | optional; without it, the system language and 12 px corners |
| Theme choices and the wallpaper (palette, image, forced colors) | `~/.local/state/quickshell/by-shell/legshell/theme.json` | optional; without it, starts on the `Limine Splash` palette |
| Clipboard history | `~/.cache/cliphist/db` | **careful**: it stores everything that was copied, **unencrypted** |

### Updating the Lucide icons

Instructions at the top of `tools/gen-lucide-icons.py` (downloads the
`lucide-static` package with `npm pack`, copies the font and regenerates
`theme/Icons.qml`).

---

## 10. Common problems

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
