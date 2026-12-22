# IPC commands

Everything the shell does can be called from a bind or a terminal.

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
| `launcher` | `toggle` / `open` / `close` | opens/closes the launcher (opens on All; closes from any section). `Super+Space` calls `toggle` |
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
| `dock` | `toggle` | turns the dock on / off |
| | `pin <id>` / `unpin <id>` | pins / unpins an app by its `.desktop` file's name, without `.desktop` (`firefox`, `org.kde.dolphin`) |
| | `set position bottom` / `left` / `right` | where it sits |
| | `set hide windows` / `always` / `never` | when it hides |
| | `set size small` / `medium` / `large` | icon size |
| | `list` | the apps in it (`*` = pinned) and their windows |
| `windows` | `next` / `previous` | opens the window switcher / moves through it (`Super+Tab` / `Super+Shift+Tab`) |
| | `confirm` / `close` | goes to the selected window / closes without switching |
| `screenshot` | `region` | screenshot: pick region / window / screen (the `Print` key) |
| | `screen` | screenshot of the focused screen, directly (opens in swash) |
| | `cancel` | closes the screenshot selection |
| `wallpaper` | `set <path>` | changes the image (absolute or `~/...`); the color source doesn't change |
| | `get` | current path |
| `theme` | `setSource palette` / `wallpaper` | where the colors come from |
| | `setPalette "<name>"` | uses a palette from `theme/palettes/`, or one of yours as `user:<name>` (and the source becomes palette) |
| | `listPalettes` | lists the palettes |
| | `setMode dark` / `light`, `toggleMode` | dark / light / toggle |
| | `setScheme <style>` | matugen style: `tonal-spot` (default), `content`, `vibrant`, `expressive`, `fidelity`, `fruit-salad`, `monochrome`, `neutral`, `rainbow` |
| | `setColor <color> "#rrggbb"` | forces a color by hand, on top of the source |
| | `resetColor <color>` / `resetColors` | removes one / all forced colors |
| | `regenerate` | runs matugen again (e.g. the image changed but kept its name) |
| | `get` | config, errors and the colors in use (JSON) |
| `palettes` | `create "#rrggbb"` | makes a palette of yours from that color (matugen, in the matugen style picked), and uses it |
| | `setColor <color> "#rrggbb"` / `setBase "#rrggbb"` | in the palette of yours in use: one color (mode in use only) / all of them again from another color |
| | `rename "<name>"` / `remove` | renames / deletes the palette of yours in use |
| `preferences` | `setLanguage pt` / `en` | language |
| | `setTheme <name>` | the look's theme: `default`, `glass`, `soft`, `solid`, `square`, `grain`, `paper`, or one of yours as `user:<name>` (sets corners, transparency, blur, border, texture, density and shadow at once) |
| | `listThemes` | the themes, `*` on the one in use |
| | `saveTheme <name>` / `deleteTheme <name>` | saves the look in use as your theme (the same name replaces it) / deletes one of yours |
| | `setRadius <0-24>` | rounded corners, in px |
| | `setTransparency <0-70>` | transparency of the bar and the panels, in % |
| | `setBlur true` / `false` | blur behind the see-through panels (Hyprland's, switched live) |
| | `setLook <key> <value>` | `border` none/thin/bold · `borderColor` outline/primary · `texture` none/grain/paper/dots · `textureStrength` light/medium/strong · `density` compact/normal/spacious · `shadow` none/soft/strong · `buttons` tinted/filled |
| | `setFont "<name>"` / `resetFont` | font of the bar and the panels / back to the default (`Noto Sans Mono`) |
| | `listFonts` | offered fonts (`*` is the one in use) |
| | `setFontSize <10-16>` | text size, in px (small and large follow, ±2) |
| | `setWallpaperDir <folder>` / `addWallpaperDir <folder>` / `removeWallpaperDir <folder>` | the folders the Wallpaper page lists (set = only that one) |
| | `setPosition <panel> <place>` | `bar` top/bottom · `notifications` top-left, top-center, top-right, bottom-left, bottom-center, bottom-right, custom · `osd` top/center/bottom/custom · `launcher` center/top/custom (`custom` = the saved place) |
| | `setCustomPosition <panel> <x> <y>` | `notifications`/`osd`/`launcher` with the top-left corner at x, y (px on the monitor) |
| | `setLauncherSize <width> <height>` | the launcher's fixed size in px (`0 0` = the default, which follows the text size) |
| | `setLauncherList <25-75>` | how much of the launcher's width goes to the list, in % (the preview gets the rest; default 40) |
| | `setBarShown` / `setBarStyle` (`classic` \| `merged`) / `setBarPosition` (`left` / `right`: merged only) / `setBarWidget` / `moveBarWidget` / `resetBarLayout` | the bar per monitor (see [Settings → Panels](usage.md#system--settings-superz)) |
| | `setAppTheme <app> <true\|false>` | whether an app's colors follow the theme: `system` (dark/light through gsettings), `gtk`, `qt`, `kde`, `kitty`, `alacritty`, `btop`, `vscode`, `zsh` (off deletes its color file; Settings → Applications → App themes) |
| | `get` | current preferences |
| `themes` | `exportFile` / `importFile` | writes your saved themes to `legshell-themes.json` in your Documents folder (`xdg-user-dir DOCUMENTS`, else `~/Documents`) / adds the ones in it to yours (the same name replaces yours) |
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
| | `setTemperature <2500-6500>` | temperature, in K (6500 = neutral: hyprsunset doesn't run) |
| | `get` | mode, whether it is active, temperature and schedule |
| `updates` | `check` | looks for a LegShell update (`git fetch`); returns at once, `get` shows the result |
| | `setAuto <true\|false>` | check on its own (at start, then every 6 h) and notify, or only when asked |
| | `get` | version, commit, branch and the last check: up to date / update available (how many commits) and when; "checking…" while `check` runs |
| | `userFiles` | each `hypr/user/` model: `synced` (replaced by the model on every update) or `yours` |
| | `setUserSync <file> <true\|false>` | sync that file or keep it yours (`inputs` or `inputs.lua`) |
| `appthemes` | `apply` | rewrites the other apps' color files now |
