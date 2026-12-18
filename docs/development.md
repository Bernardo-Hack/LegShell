# Working on LegShell

How the code is organized and the conventions to follow. Inside the bar and the
launcher: [bar.md](bar.md) and [launcher.md](launcher.md).

## Repository layout

```
legshell/                   cloned to ~/.local/share/legshell
  install.sh  update.sh  uninstall.sh  packages.txt
  shell/                    the shell (QML)       → linked at ~/.config/quickshell/legshell
  hypr/
    hyprland.lua            config entry point    → linked at ~/.config/hypr/hyprland.lua
    legshell/               updated with LegShell → linked at ~/.config/hypr/legshell
      shell.lua             what the shell needs: its keys, launcher submap, lock
                            screen settings, blur
      rules.lua             general window rules (dialogs, utility windows, PiP,
                            opacity, fixes): the full config only
      autostart.lua         the session environment for systemd
      integrate.lua         both, for those who keep their own config
    user/*.lua              models: copied ONCE to ~/.config/hypr/user (yours):
                            LegShell's look, animations, layouts, workspaces,
                            binds and its game/app rules
  greeter/                  login screen (greetd): install.sh, update.sh
  systemd/                  legshell.service (qs -c legshell), cliphist-images.service
  docs/                     how the code works: bar.md, launcher.md
  tools/                    check.sh, migrate-old-layout.sh, migrate-noctalia.sh,
                            gen-lucide-icons.py, gen-emoji.py, gen-textures.py
```


The Hyprland config loads `user/variables.lua`, then `legshell/shell.lua`,
`legshell/rules.lua` and `legshell/autostart.lua`, and finally the rest of your
`user/*` (which can change anything). `legshell/` is updated along with
LegShell: don't edit it, override it in `user/`. It holds what the shell can't
work without, plus the general window rules almost nobody wants different
(dialogs and utility windows float, Picture-in-Picture, apps kept solid, the
XWayland drag fix). Everything else — the look, animations, layouts,
workspaces, the window/workspace/app binds, the game and app rules — starts as
LegShell's models in `hypr/user/` and then belongs to the user: updates never
change it. A `user/` file that doesn't exist is skipped.

Keep it that way: a new Hyprland setting the shell depends on goes into
`legshell/shell.lua` (so `--integrate` installs get it too); a general window
rule into `legshell/rules.lua` (a user undoes one by setting the same property
again in `user/rules.lua`); anything that is a matter of taste goes into the
`hypr/user/` models.

## Checking your changes

```sh
tools/check.sh
```

Runs without touching the running shell: shell scripts and Lua files parse,
Hyprland accepts the config (`Hyprland --verify-config`, on the repo's defaults
and `user/` templates), JSON files are valid, every QML file imports the modules
of the types and singletons it uses, every `I18n.t("...")` text has an English
entry, and the launcher's Shortcuts parser understands the binds files.
`--qmllint` also runs `qmllint` (informational: it doesn't know Quickshell's
types). Run it before every commit.

After changing the shell's code, the login screen needs
`greeter/update.sh` to get the changes.

## Conventions

**Animations:** they use the **same speed curve as Hyprland's windows**. The
theme asks Hyprland (`hyprctl animations -j`) which bezier curve the `global`
animation uses and applies it to every shell animation (it is the same curve:
QML's `Easing.BezierSpline` uses the same two control points). Change the curve
(in `user/animations.lua`) and the shell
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

**Theme changes** fade, in `Theme.anim.fade` (700 ms): the wallpaper
cross-fades (`wallpaper/Wallpaper.qml`: the new image loads hidden on top and
fades in once decoded), and each of `Theme.colors` has a `Behavior`, so the
colors (and the panels' transparency) move to the new ones together. Not in
the first second after startup (`Theme.fadeColors`). While they fade,
`Theme.colorsFading` is true: `ColorAnim` then follows at once (a hover
animation restarted on every frame of the fade would lag and jump at the end),
and `services/WindowLook.qml` waits for the colors to settle before sending
them to Hyprland (once, instead of on every frame). Something that runs a
command or writes a file from a color should read `ColorScheme.colors` (the
final values) or wait the same way.

**Reusable parts** (in new code, use these instead of repeating):

- Folders: `components/` only has parts used by **more than one** part of the
  shell (bar, launcher, panels). Those only the bar uses are in `bar/`:
  `bar/parts/` (`BarItem`, `Capsule`, `BarTip`, `MarqueeText`) and `bar/popups/`
  (`BarPopup`, `CalendarPopup`, `ClockPopup`); the widgets in `bar/widgets/`.
  A new subfolder becomes a module (`qs.bar.parts`) and only works once
  imported (`import qs.bar.parts`) in some file.
- `components/Surface.qml`: the background of the bar, panels, cards and
  popups (the panel color with the theme's transparency, its outline and its
  texture, from `Theme.surface`), and its shadow. Spacing comes from
  `Theme.spacing`, which the theme's density scales: use it instead of fixed
  numbers for room.
- `Surface` is an `Item`: its children go into `contentItem` (a default
  property alias), and `color`, `radius`, the per-corner radii and `border`
  are aliases of its background. To cut the children at its edges, use
  `clipContent: true`, never `clip` (that cuts the shadow too).
- **Room for the shadow:** the shadow is drawn outside the surface (a
  `RectangularShadow` with the surface's shape cut out by an inverted mask, so
  it never greys a see-through panel), so a window the size of its surface
  cuts it. Such a window grows by `Theme.surface.shadowRoom` on each side (0
  without shadow), places the surface that far in, and sets a `mask` so the
  extra room lets clicks through. Done in `AnchoredPopup` (`pad`,
  `innerWidth`/`innerHeight`), the tooltips, `OsdPopup`, `NotificationPopups`
  (less room toward a close screen edge, so the cards stay put) and
  `DockPanel`. A popup's anchor point moves the same amount toward its item:
  `components/PopupPlace.js`. Full-screen windows (launcher, session menu,
  polkit, window switcher) need nothing; the bar has `shadow: false`.
  Anything drawn as a panel uses it instead of a `Rectangle`, so the theme
  (Settings → Appearance → Theme) reaches everything the same way.
- `components/AnchoredPopup.qml`: a card attached to an item (anchor, click
  outside closes, entry animation, keys). Built on it: `bar/popups/BarPopup.qml`
  (the bar's panels: calendar, clock — the card animates its size) and
  `PopupMenu` (menus).
- `components/OverlayWindow.qml`: a full-screen window over everything that
  takes the keyboard (launcher, session menu, dialogs, lock and login
  screens); `name` is the layer's namespace. Behind a dialog, darken with
  `Theme.colors.scrim`.
- `components/HintText.qml`: secondary text (small, regular, the outline
  color); `components/PasswordField.qml`: the lock screen's and polkit's
  password box; `components/WheelStep.qml`: mouse-wheel notches as steps;
  `components/WindowTip.qml`: the hover hint box of a bar, dock or launcher.
- `services/HyprQuery.qml`: several `hyprctl <query> -j` read in one process,
  as one object (`onDone: data => ...`).
- `bar/parts/Capsule.qml` with `clickable: true` + `onClicked`: a bar capsule
  that changes color on hover. `bar/parts/BarTip.qml`: a bar item's floating
  tooltip (the state lives in `services/Tooltip.qml`).
- `config/JsonStore.qml`: a JSON state/config file (saves once per change,
  ignores its own write, creates the file the 1st time).
- `config/TimeUtil.js`: `pad2`, `formatMinutes`, `stepMinutes`, `inRange`,
  `utcOffset`, `duration`, `capitalize`, `normalize` (the search's
  lowercase-without-accents). `Run.scoped(argv)`: a helper that must outlive
  a shell restart (wl-copy).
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

## Updating the emoji list

`tools/gen-emoji.py` downloads Unicode's latest `emoji-test.txt` and CLDR's
annotations, then rewrites `shell/assets/emoji.json` and its `LICENSE-emoji`.
Part of every release (below). A new language for the shell also goes into
its `LANGS`.

## Panel textures

`tools/gen-textures.py` draws the textures of Settings → Appearance → Texture
into `shell/assets/textures/` (plain Python, nothing downloaded, fixed seed:
running it again gives the same files). Each is a 128×128 white tile that
repeats without seams, the pattern in its alpha. `components/Surface.qml`
tiles it, cuts it to the rounded shape with a `MultiEffect` mask, tints it
with the text color and draws it at `Theme.surface.textureOpacity`. A new
texture = a function there + its name in `Preferences.lookOptions.texture` +
a label in the settings page.

## Updating the Lucide icons

Instructions at the top of `tools/gen-lucide-icons.py` (downloads the
`lucide-static` package with `npm pack`, copies the font and regenerates
`theme/Icons.qml`).

## Releasing a version

1. Run `tools/gen-emoji.py`. If `shell/assets/emoji.json` changed, check that
   `noto-fonts-emoji` draws the new ones (Emojis tab) and add a CHANGELOG line.
   Users get the list through `update.sh`'s `git pull`; it is never generated
   on their machines.
2. Move the "Unreleased" notes in [CHANGELOG.md](../CHANGELOG.md) under a new
   version heading (`## 0.2.0 — YYYY-MM-DD`).
3. Commit, then tag it: `git tag -a v0.2.0 -m "LegShell 0.2.0"`.
4. `git push origin main --follow-tags`.

`install.sh` records the version it installed (`git describe --tags`) in
`~/.local/state/legshell/install.env`.
