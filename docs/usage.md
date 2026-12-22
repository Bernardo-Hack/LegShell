# Using LegShell

What each part does and its keys. Installing: [install.md](install.md); the IPC
commands for your own binds: [ipc.md](ipc.md).

## Bar

Each monitor's bar has one of two **styles** (Settings → Panels → Bar → Style):

- **Widgets only** (the default): the widgets in three sections (left, center,
  right), at the top or the bottom.
- **Widgets + apps**: the widgets at the two ends and the [dock](#dock)'s apps
  in the middle (pinned and open, the same clicks, menu and drag as the dock),
  centered on the bar and using the room up to the widgets (with many apps,
  the icons get smaller). The middle section's widgets join the end of the
  first one. It's thicker (the dock's icon size: Settings → Panels → Dock → Icon size)
  and can also stand at the **left** or **right** side of the screen; there the
  widgets turn compact: the clock is hours over minutes, the date only the
  day, the workspaces and the tray a column, the usage numbers under their
  icons, the active window only its icon and the media player only its record
  (the rest is in the tooltips). The dock doesn't show on that monitor.

  With a side bar on a **scrolling** workspace, the neighboring column that
  peeks at the screen's edge goes on under the bar. Crossing it on the way to
  the bar gives it the focus (focus follows the mouse), and with Hyprland's
  default `scrolling:follow_focus = 1` a click on the bar then counts as a
  click on it and centers it, one column per click. The `hypr/user/layouts.lua`
  model sets `follow_focus = 2`: a click only brings a column into view when at
  least 40% of it shows (`follow_min_visible`); keybinds always do. If your
  `~/.config/hypr/user/layouts.lua` came from an older model, add that line.

Hover over any item to see a **floating tooltip** (right below it, above it with the bar at the bottom, beside it with the bar at a side): CPU/GPU/memory usage, the full window title, the long date, the running timer/stopwatch, the song and its time, how many notifications, the connection and the IP, the volume and the sound output, the apps using the microphone/camera/screen, the name of each tray icon and each workspace with how many windows it has. It shows up after half a second; moving to the neighboring item, it switches right away. It hides while a bar panel (calendar, clock, tray menu) is open.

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
| Network | opens the launcher on the **Network** page (again: closes it) | | red = no connection |
| Volume | mute | opens `pavucontrol` | scroll = ±5% |
| Power (end) | opens the session menu | | |

## Launcher (`Super+Space`)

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
| `Super+Space` | opens on All; with the launcher open, closes it, whatever the tab |
| `Super+D` / `V` / `.` / `A` / `N` / `X` / `Z` | Apps / Paste on Clipboard / Paste on Emojis / Media / Notifications / System on Hardware / System on Settings — the key is written on each tab (at the top; shared tabs show the 1st part's). In a shared tab, the key takes the cursor to its part (also with the launcher already open on the tab). Already on the tab (and the part), it closes |
| `Shift+←` / `Shift+→` | previous/next section (tab) |
| `↑` / `↓`, `Tab` / `Shift+Tab`, `Ctrl+K` / `Ctrl+J` | move the cursor (in the list, or on the page — see below) |
| `Enter` | the item's action (table below) |
| `Shift+Enter` | alternate action (table below) |
| `→` / `←` | in the Hardware and Settings sections: enter the category's page / go back to the list (see below) |
| `Delete` | deletes the item (clipboard), dismisses (notification) or forgets (Wi-Fi network / Bluetooth). With the cursor in the middle of the typed text, deletes the letter ahead |
| `Shift+Delete` **twice** (within 3 s) | deletes **everything** in the section: the whole clipboard history (except the **pinned** items) / all notifications. The 1st time the footer warns in red; `Esc` cancels |
| `Ctrl+P` | Clipboard: **pins** the item (or unpins a pinned one). Pinned items stay at the top of Paste, with a pin, stored separately (`~/.local/state/quickshell/by-shell/legshell/pins/`): neither "delete all" nor cliphist's limit removes them. `⌦` on a pinned item unpins it; the preview has a **Pin** / **Unpin** button |
| `Esc` | with the cursor on the page, goes back to the list; otherwise clears the search; with an empty search, closes |
| `Super+Space` | closes (from any tab) |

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

**Shortcuts**: Hyprland's binds, read from `~/.config/hypr/legshell/shell.lua`
(the shell's keys) and `~/.config/hypr/user/binds.lua` (yours; the app names from
`user/variables.lua`), with what each one does and the group from the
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

### System → Hardware (`Super+X`)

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
| **Audio** | three collapsible sections, **Output** (open), **Input** and **Cards turned off**, each header with how many and which is in use; the outputs and inputs as cards side by side (one with nothing plugged in, like a laptop's HDMI outputs or headset mic with no cable, is left out unless it's in use; `pactl`/pavucontrol still list it) (three per line from three on), each a **volume ring** (like the clock's timer: the arc is the volume, scroll anywhere over the card or `←/→` to change it, 5% a step; click the icon in the middle to mute), its name, "in use" / "⏎ use" / "muted", and its **sound card's profile** (pavucontrol's Configuration tab: Analog Stereo Output, + Mono Input, Digital (IEC958), Pro Audio, Off… only the available ones; through `pactl`). A card that gives an output and an input (a headset) shows the same profile on both. A card turned **Off** has no device, so it shows under **Cards turned off**, to turn it back on. (Each app's volume is in the **Media** tab) | makes it the default; on the one in use, opens its profile; `⇧⏎` mutes; section: opens/closes it |
| **Brightness** | one card per monitor (a laptop's own screen too) with a **brightness ring** (scroll anywhere over the card or `←/→`: 5% a step), its output and model, and 0/25/50/75/100% buttons (the current one marked; the laptop screen stops at 1%, since 0 can turn it fully off). A monitor that doesn't answer shows "didn't answer" and is tried again each time the page opens; **night light**: mode, temperature and schedule | night light: Off → On → Automatic |
| **Network** | live download/upload beside a 60 s graph; **Cable** (connected, IP, link speed, "no internet") and **Wi-Fi** on/off side by side; then one **collapsible section per Wi-Fi network** (signal, saved/open/protected, security, %; the connected one starts open): the connected one has **Disconnect** (with its IP), **Connect automatically** (a switch: the NetworkManager connection's autoconnect, through `nmcli`) and **Forget this network**; a saved one, **Connect** and the same two; an open one, **Connect**; a protected new one, a **Password** field (opens and takes the cursor when the section opens; the eye shows it; 8–63 characters; saved only if it connects; if it fails, the reason shows under it: wrong password, timed out, out of range…). Enterprise (EAP) networks, hidden networks and a fixed IP: **Advanced settings…** opens `nmtui` | section: opens/closes it (`⌦` forgets a saved network); the rest: as written on each |
| **Bluetooth** | on/off, scan, paired devices (and new ones, during a scan) | on/off; connect/disconnect; new = pair (and mark as trusted) |
| **Power** | power profile (Power saver / Balanced / Performance, from `power-profiles-daemon`), warnings when performance is reduced (temperature) or an app holds a profile; on a laptop, the battery (%, charging, time left); **When idle**, two by two: lock after / turn off the screens after / suspend after (selects: Never or minutes) and **Keep awake** (ignores those times until turned off or the shell restarts; not saved; no note on the page) | next profile / next option (`←/→` too) |

Everything works with the mouse too: clicking a row selects it, sliders drag (or
scroll with the wheel), and there are trash buttons to forget.

**Night light** (through `hyprsunset`): makes the screen warmer. **On** =
always; **Automatic** = only during the schedule (default 18:30 → 06:30, it can
cross midnight; `←/→` or `−`/`+` change it in 15 min steps). The temperature
bar grows towards warm: at the left end it's **neutral** (6500 K: the normal
colors, `hyprsunset` doesn't even run), at the right 2500 K (very warm); `→`
warms 250 K, `←` cools (a wheel notch too). It
is saved in `~/.local/state/quickshell/by-shell/legshell/nightlight.json`.

The Bluetooth device and Wi-Fi network scans only run **while the launcher is
open**. An external monitor's brightness goes over the video cable (DDC/CI),
so the monitor takes a moment to apply it.

### System → Settings (`Super+Z`)

The settings **of the shell itself** (the Hardware section is the computer's).
Same workings: categories on the left, page on the right, same keys.

| Page | What it has | `Enter` on the control |
|---|---|---|
| **Appearance** | three collapsible sections (**Colors** open; the headers sum them up: palette · mode, theme · corners · transparency, font · size). **Colors**: color source (Palette / Wallpaper), mode (three buttons: Dark / Light / **Automatic**: light by day and dark by night — **The day (sun)**: from sunrise to sunset in the Weather city, computed by the shell itself, offline; with no city, or **Fixed hours**: "Light from" / "Dark from", `−/+` or `←/→` in 15 min steps; picking Dark or Light by hand turns automatic off), with Wallpaper as the source, **matugen style** (a select — `⏎` or a click opens the list of the 9 styles, each with the colors it would give the current wallpaper, background + 3 accents as in the palettes, and the button shows the ones of the style in use; generated when the page opens, ~1 s the first time, and cached per wallpaper; it only shows with Wallpaper as the source, and new palettes are made in the style last picked there). With Palette as the source, below it come **New palette**, the list of **palettes** with color samples and, for one of yours, its editor. **New palette**: type one color (`#7c6cff`) and matugen makes a whole palette from it, light and dark, in the matugen style picked above; it's saved as "My palette", put in use and opened for editing. Each of yours has an **Edit colors** button (or `⏎` on the one in use) that puts it in use and opens its editor right under it (**Close**, or `⏎` again, folds it; it starts folded): its **Name**, its **Base color** (changing it remakes every color), the **16 colors** of the mode in use (each one a `#rrggbb` with a sample; it shows at once; switch the mode to edit the other one's) and **Delete this palette**. Yours are files in `~/.config/legshell/palettes/`, in the same format as the ready ones (a Noctalia palette dropped there shows up too); their terminal colors are made from them Then the **Theme**: a select with ready-made looks that set every option below at once — **Default** (12 px, solid, thin border), **Glass** (16 px, 45%), **Soft** (24 px, 20%, no border, spacious, soft shadow), **Solid** (6 px, no border, no blur, soft shadow, filled buttons), **Square** (0 px, 10%, bold border, compact, no blur, filled buttons), **Grain** (15%, grain texture), **Paper** (8 px, paper texture, no blur, soft shadow), then **your own themes**. Changing any option by hand makes it **Custom**; putting the values back finds the theme again. While it's Custom, **Save as a theme** (`⏎` to type a name, `⏎` again saves) keeps the look under that name, in the same list (the same name again replaces it); while one of yours is in use, **Delete this theme** removes it (the look stays). **Export my themes** writes all of yours to `legshell-themes.json` in your Documents folder (`~/Documents`, or the one `xdg-user-dir DOCUMENTS` names; created if missing) (to take them to another computer or share them); when that file exists, **Import themes** adds the ones in it to yours (the same name replaces yours). Below it, **rounded corners**: slider from 0 to 24 px + Square / Default (12) / Very round, with samples. Everything follows: bar, launcher, buttons, pills and the windows' corners (Hyprland's `decoration.rounding`; `legshell_window_rounding = false` in a `~/.config/hypr/user/` file keeps yours) (at 0 everything is square). **Transparency** of the background of the bar, launcher, session menu, OSD and notifications: from 0% (solid) to 70%, with Solid / 15 / 30 / 50% shortcuts and, after them, the **Blur** switch (`⏎` on the row flips it too): it blurs what shows through the see-through panels (Hyprland draws it; its strength is `decoration.blur` in `~/.config/hypr/user/decorations.lua`, shared with the windows). **Density**: Compact / Normal / Spacious, the room inside and between things (75% / 100% / 125%). **Border** of the panels, popups and cards, one select for thickness and color: None, or Thin / Bold · subtle (the outline color) / accent (the primary color); the bar shows it only on its inner side. **Texture**, one select for the pattern and its strength: None, or Grain / Paper / Dots · light / medium / strong, a faint pattern over the panels (in the text color, so it shows in dark and light). **Shadow** comes last. **Shadow**: None / Soft / Strong, under the panels, popups, menus, tooltips, OSD, notifications and dock (not the bar); only around them, never showing through a see-through panel, lighter the more see-through the panel is, and with Blur on always too light for Hyprland to blur behind it (that made a band like a second panel); the windows get the same shadow (Hyprland's `decoration.shadow`, set by the shell; `legshell_window_shadow = false` in a `~/.config/hypr/user/` file keeps yours). The windows' border and glow follow the theme too: primary on the focused window, outline on the others, as see-through as the panels' border (`legshell_window_border = false` keeps yours). Then **Buttons**: Tinted (a light tint of their color behind colored text) or Filled (solid in their color: the chosen option, and action buttons like "Use"; the options not chosen stay tinted), next to **Density**. Choices with more than two options are selects (`⏎` opens the list). **Font** (the section that was its own page): the text **size** (slider from 10 to 16 px + Small / Default (12) / Large: the bar, the launcher's rows and tabs and the buttons grow along) and the **font** of the bar's and panels' text: the default (`Noto Sans Mono`) and the installed fonts, each written in itself. Noto's variants for other scripts and icon-only fonts are left out. The icons (Lucide) don't change | options: next (`←/→` too); corners ±2 px and transparency ±5% with `←/→`; palette: starts using it |; font: uses it (`←/→` on the size: ±1 px)
| **Panels** | one collapsible section per panel (the header shows a summary of its settings; `⏎` or a click opens/closes it; all start closed). **Bar**: each monitor has **its own** bar. **Monitor**: with more than one, **Editing** picks the monitor the page edits (by output name, `DP-3`, `HDMI-A-1`; the focused one shows as "(current)") — everything below applies only to it: **Style** Widgets only or Widgets + apps (see [Bar](#bar)), **Bar enabled** (a switch: `⏎` or a click turns the bar on/off), **Position** top or bottom, and left or right for Widgets + apps (at the bottom, the calendar, the clock and the tray menu open upward; at a side, beside the bar). **Widgets**: the three sections side by side (Left, Center, Right; with Widgets + apps, two: Start and End) with the widgets in order, as chips — **drag** one to change the order or take it to another section (a line shows where it will land); **click** (or `⏎`) turns it on/off (off is dimmed, and isn't even created on the bar). With the keyboard: `⇧⏎` picks the chip up, `←/→` move it (past the end, it goes to the neighboring section), `↑/↓` switch sections, `⏎` drops it. Small icons side by side (keep awake, notifications, network, volume) share a capsule. Each style keeps its **own** position, order and widgets on/off: changing the Widgets + apps bar leaves the Widgets only one as it was, and the other way around (the first time, Widgets + apps starts as a copy of Widgets only). **Restore the default order** shows up when the order was changed; **Use these widgets on the other monitors** copies the order and the on/off state to the same style on the other monitors. A new monitor starts with the default bar: Left: launcher, system usage, workspaces, active window · Center: date, keep awake, privacy, clock · Right: media, tray, notifications, network, volume, power. Widgets + apps, by default: Start: launcher, workspaces, date, clock, media, privacy, keep awake, active window, system usage · End: tray, notifications, network, volume, power. Also over IPC: `qs -c legshell ipc call preferences setBarShown DP-3 false`, `setBarPosition DP-3 bottom`, `setBarStyle DP-3 merged`, `setBarWidget DP-3 tray false`, `moveBarWidget DP-3 clock left 0`, `resetBarLayout DP-3` (`setPosition bar bottom` changes the default for monitors without their own position). **Dock**, the same on every monitor: **Dock** on/off; **Position** bottom / left / right; **Hide** when a window touches it / always / never; **Icon size** small / medium / large (also the apps' size in a Widgets + apps bar, so it shows with the dock off when such a bar exists). Pinning and the order: on the dock itself (right click, drag) — see [Dock](#dock) **Notifications**: **Position** (a select, `⏎` opens the list) in one of the corners or at the center of the top/bottom edge (they slide in from the nearest side), or **Custom…**, and beside it **Custom position…**. **OSD** (the volume/brightness indicator): **Position** at the top, middle or bottom, and beside it **Custom position…**. Each Custom position… opens the editor over the monitor, with a preview of the panel to **drag** (snaps to the center and the edges; `⇧` while dragging = no snapping; clicking the screen moves the preview there) and a **floating toolbar** with **X/Y** (in px from the monitor's top-left corner; `↑/↓` in the field = ±1, `⇧` ±10), Center, Cancel and Save. In the editor: `←↑↓→` moves 1 px (`⇧` 10), `⏎` saves, `esc` cancels. If it doesn't fit (smaller monitor, several notifications), the panel is pushed inside the screen. **Launcher**: **Position** and, beside it, **Size and position…**; **fixed** size (it doesn't grow or shrink with the content; the list and the preview scroll inside) and position at the center, at the top or custom. That button opens the same editor with the launcher's preview, which can also be **resized** from the right/bottom edges and the corner (or `Alt+←↑↓→`), with **W/H** fields in the toolbar and **Default size**. The **line between the list and the preview** can also be dragged (or the **List %** field): how much of the width goes to the list, from 25% to 75% (default 40%; **Default size** resets it too). Left centered, it is saved as "centered" (stays centered on another monitor) | options: `⏎` applies (`←/→` go to the next one); on the chips, `⏎` turns on/off and `⇧⏎` picks up/drops | |
| **Wallpaper** | **one collapsible section per folder** (default `/usr/share/wallpapers`; each searched up to 3 levels deep), the one with the wallpaper in use open: its images as thumbnails, three per line; the header says how many and which is in use, and has **Remove** (trash icon; hover says it only leaves the list, the images stay on disk; `⌦` on the header does the same). Last, **Add a folder**: `⏎` to type a path (`/…` or `~/…`), `Tab` completes it like a terminal (one match: the whole folder; several: as far as they agree, and they're listed under the field), `⏎` again adds it. Also over IPC: `addWallpaperDir`, `removeWallpaperDir`, `setWallpaperDir` (only that one) | uses the image (if the colors come from the wallpaper, they follow); section: opens/closes it |
| **Weather** | the city for the clock panel's weather: **Search** (`⏎` edits the field, `⏎` again searches Open-Meteo) lists the cities with that name (state and country), `⏎` picks one; the chosen one shows below (`⏎` removes it). **Unit**: °C / °F. Only the searched name and the city's coordinates leave the computer; no account or key needed | uses the option |
| **Applications** | **Terminal**: a select with Automatic (`$TERMINAL`, otherwise the first one installed) and the installed terminals; used by terminal apps, by `nmtui` (the Network page's Advanced settings) and by `>` commands. It also says whether apps are started through `uwsm`. **App themes** (a collapsible section, closed at first): one switch per app whose colors follow the theme ([Other apps' colors](#other-apps-colors)) — Dark / light for the system (gsettings), GTK 3 / 4, Qt (qt6ct), KDE apps, kitty, Alacritty, btop, VSCodium and zsh (Powerlevel10k); the header counts how many are on. Each one's subtitle says when the app picks the colors up (live, when reopened, at the next prompt), or what's missing for it to read them (not installed, the line its config needs, the VSCodium extension), checked when the page opens. Off, the shell deletes that app's color file and it goes back to its own colors (kitty at once, zsh at its next prompt, the others when reopened); KDE's colors live in the shared `kdeglobals`, so off only stops updating them, and the system switch off leaves gsettings alone | `⏎` opens the list; on a switch: flips it |
| **Language & time** | **Language**: Português (Brasil) / English (with no saved choice, follows the system language, `$LANG`), the whole UI switches right away. **Date & time** (the computer's clock, through `timedatectl`): the current time and time zone and whether it synced; **Set the clock** automatically (over the internet, NTP) or manually (manual shows **Set**: a field, `⏎` edits, `DD/MM/YYYY hh:mm` or just `hh:mm` = today, `⏎` applies); **Motherboard clock** in UTC or local time, beside it (local time only with Windows on the same PC: hover the (i) next to its title); **Region** + **Time zone** (two selects, side by side: the region picks the cities in the list). These changes ask for the administrator password (the polkit dialog, which takes the launcher's keyboard while open); that's why `←/→` don't touch them, only `⏎` or a click | uses the language / the option |
| **LegShell** | beside the page's title, the installed **version** (the newest release in `CHANGELOG.md`, the commit, its date, the branch, and how many files you changed in the repo); then **updates** beside **Check on its own**: opening the page runs `git fetch` (no password prompt, up to 30 s) and says "Up to date" or **Update** with how many changes; then **Hyprland files**, a switch per `~/.config/hypr/user/` file: the ones turned on are replaced by the repository's model on every update (yours backed up in `~/.local/state/legshell/user-sync-<date>/`; the rest are yours and never change; the full install only); then a section **What the update brings** (their commit subjects) and the **changelog**, one collapsible section per version ("Not released yet" open) | Update: opens `update.sh` in the terminal (it pulls, runs `install.sh` again, may ask for sudo, and restarts the shell); up to date: checks again. A Hyprland file: `⏎` or a click turns its sync on/off (applied the next time `update.sh` runs, even with nothing new to pull). **Check on its own** (on by default): 3 minutes after the shell starts, then every 6 hours; a new update is notified once (its **View** button opens this page) |

They are saved in `~/.local/state/quickshell/by-shell/legshell/preferences.json`
(language, corners, transparency, font and size, wallpaper folder, the dock and
its pinned apps) and
`theme.json` (colors and wallpaper).

### Media (`Super+A`)

On the left, the open players (Spotify, Firefox, mpv… anything that speaks
MPRIS), with the cover and the track; on the right, what is playing: cover,
title / artist / album, **progress** (drag it to jump elsewhere), shuffle /
previous / play-pause / next / repeat (off → list → track) buttons, a
**visualizer** (spectrum bars, bass on the left and treble on the right) and the
player's own volume, when it has one (the mouse wheel over the player's row in
the list changes it too, ±5% a notch).

In the list, below the players, **App volume**: each app playing sound right
now (Spotify, Firefox, Discord, a game… player or not), with its icon and
volume. Selected, `←/→` changes ±5% and `⏎` mutes/unmutes; the mouse wheel over
its row also changes it ±5% a notch (the list doesn't scroll there); the preview shows a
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

## Session menu (power button or `Super+Alt+C`)

| Key | Does |
|---|---|
| `1` … `5` | Lock, Log out, Suspend, Reboot, Shut down |
| `←` / `→` (or `H` / `L`, `Tab`) | navigate |
| `Enter` / `Space` | confirm |
| `Esc` | cancels the countdown; with no countdown, closes |

**Suspend**, **Reboot** and **Shut down** wait 3s with a progress bar. Picking
the same action again (or `Esc`) cancels.

## Notifications

- **Popups** show up in the bottom-left corner of the focused monitor (elsewhere:
  Settings → Panels → Notifications) and go away after ~5s (or the time the app asks for).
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

## OSD

Shows up at the bottom center of the focused screen (or at the top / middle:
Settings → Panels → OSD) when the **volume**, the **microphone mute**, **Caps Lock**
or **Num Lock** change, and with **media**: play (▶ Playing), pause
(⏸ Paused), stop (⏹ Stopped) and song change (the song's name, with the artist
above). The volume also shows the device's name.

## Window switcher (`Super+Tab`)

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

## Dock

The **pinned apps** and the **apps with windows open** (after a separator),
one dock per monitor. Each app shows once, with its windows grouped by its
`.desktop` file (or by window class, when there's none). Under each open app
(on the screen's side), a line split in one part per open window (up to 6); the
focused app's line is in the accent color, its focused window's part solid,
and its icon is highlighted.

| On an icon | Does |
|---|---|
| click | an app with no window: opens it (through `uwsm` when installed); with windows: goes to the most recent one (switching workspace); the focused app: goes to its next window (clicking again goes through all of them) |
| middle click | opens a new window |
| right click | menu: its windows (up to 8, to go to one), **New window** (**Open**), **Pin to dock** / **Unpin from dock**, **Close window(s)** (asks the app to close, like its own close button) |
| drag a pinned app | changes its place among the pinned ones (a line shows where it will land) |
| mouse over it | the app's name |

**Hiding** (Settings → Panels → Dock → Hide): **When a window touches it** (default) —
on a workspace with no window in its area it stays in view; a window in its
area (or one in fullscreen) makes it slide out. **Always** — only with the
mouse. **Never** — always in view. Out of view, a thin strip at the screen's
edge (along the dock) brings it back when the mouse touches it; it stays while
the mouse is on it or its menu is open. It doesn't keep space for itself
(windows use the whole screen), but it sits inside the space the bar keeps: with
the bar at the bottom, the dock goes right above it.

**Settings → Panels**, Dock section: on/off, position (**bottom**, **left** or **right**, the
same on every monitor), hiding and icon size (small / medium / large). The
pinned apps are saved by their `.desktop` id in `preferences.json` (an
uninstalled one stays saved but isn't shown). Over IPC: `qs -c legshell ipc
call dock pin firefox`, `unpin`, `list`, `toggle`, `set position left`
([ipc.md](ipc.md)).

On a monitor whose bar is **Widgets + apps**, the apps are in the bar and the
dock doesn't show there (the Dock section of Settings → Panels still sets their icon size, and the
pinned apps are the same).

The windows come from `hyprctl clients -j`, read again on Hyprland's window
and workspace events, and every 2 s while a floating window is in view (moving
or resizing one sends no event).

## Locking the screen (`Super+L`)

The shell's own lock screen, through Wayland's lock protocol
(`ext-session-lock`): Hyprland shows nothing but it until unlocked. On each
monitor: the blurred and darkened wallpaper, the time, the date, the user and
the password field (what is typed applies to all monitors). The password is
checked by **PAM** (`/etc/pam.d/login`, the same as the terminal login).
`Enter` checks, `Esc` clears the field. It warns about a wrong password and Caps
Lock being on.

It **appears** fading in over the desktop and, with the right password,
**disappears** fading out (revealing the windows) before releasing the lock.
For that, Hyprland must keep drawing the desktop under the lock
(`misc.session_lock_xray = true`, set in `legshell/shell.lua`). While locked
nothing shows through, because the lock screen is opaque. Without that option,
the transition fades to black.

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
> and keeps everything locked. With `misc.allow_session_lock_restore = true`
> (also in `legshell/shell.lua`), just go to a terminal (`Ctrl+Alt+F3`), log in and run
> `systemctl --user restart legshell`: the shell comes back and takes over the
> lock again.

## Administrator password (polkit)

When an app asks for administrator permission (mounting a disk, `pkexec`,
changing a system setting), the shell shows a password dialog in the middle of
the screen, in the same style as the lock screen. `Enter` authenticates, `Esc`
refuses. To test: `pkexec true`.

Only one agent per session: if another one is already registered (Noctalia's,
for example), this shell's can't register and the log warns *"An authentication
agent already exists"*.

## Login screen (greetd)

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

## Screenshots (`Print`)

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

## Wallpaper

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

## Theme and colors

The colors come from **one of two sources**, and you can switch at any time:

- **Palette** (manual choice): a file in `theme/palettes/`. One ships with it,
  `Limine Splash` (the default). To make your own, copy that JSON file, rename
  it and edit the colors; it shows up in the list by itself. The format is the
  same as Noctalia's palettes, so those work here too. If the chosen palette's
  file is gone, the shell goes back to `Limine Splash`.
- **Wallpaper** (dynamic): `matugen` generates the colors from an image
  (Material You). While it generates (or if `matugen` fails), the palette stays
  in effect.

On top of either one, you can **force a specific color** by hand
(`qs -c legshell ipc call theme setColor primary "#ff5555"`).

Everything changes **live** and is saved in
`~/.local/state/quickshell/by-shell/legshell/theme.json`, which can also be edited
by hand (the shell notices when the file is saved). The commands are in
[ipc.md](ipc.md).

Color names: `primary`, `secondary`, `tertiary`, `error`, `surface`,
`surfaceVariant`, `outline`, `shadow`, `hover` and the `...Text` versions (the
color of text/icons **on top of** that color, e.g. `primaryText`).

## Other apps' colors

Whenever the theme changes (palette, wallpaper, dark/light, forced color), the
shell rewrites the other apps' color files:

| App | File | For it to use |
|---|---|---|
| GTK 3 / 4 (with the `adw-gtk3` theme, from the `adw-gtk-theme` package) | `~/.config/gtk-3.0/quickshell.css`, `gtk-4.0/quickshell.css` | `@import url("quickshell.css");` in each folder's `gtk.css` |
| kitty | `~/.config/kitty/themes/quickshell.conf` | `include themes/quickshell.conf` in `kitty.conf`, after your `background_opacity` |
| alacritty | `~/.config/alacritty/themes/quickshell.toml` | `import = ["~/.config/alacritty/themes/quickshell.toml"]` |
| btop | `~/.config/btop/themes/quickshell.theme` | `color_theme = "quickshell"` in `btop.conf` |
| Qt (qt6ct) | `~/.config/qt6ct/colors/quickshell.conf` | `color_scheme_path=` and `custom_palette=true` in `qt6ct.conf` |
| KDE apps | `~/.local/share/color-schemes/quickshell.colors` | the shell already puts the colors in `kdeglobals` |
| VSCodium / VS Code | `~/.cache/matugen/vscode-colors` and `vscode-colors.json` | the [Matugen Theme](https://open-vsx.org/extension/haikalllp/matugen-theme) extension and its **Matugen** (or **Matugen Bordered**) color theme; skip its README's matugen setup: the shell writes these files, with a palette too |
| zsh with Powerlevel10k | `~/.config/legshell/p10k-colors.zsh` | `source ~/.config/quickshell/legshell/assets/p10k.zsh` in `~/.zshrc`, after `source ~/.p10k.zsh` |

kitty, alacritty and VSCodium switch right away, zsh at its next prompt; the
others, when the app is reopened. Each app can be left out in Settings →
Applications → App themes (`preferences setAppTheme <app> false`): its file is
deleted and the app keeps its own colors.
Powerlevel10k: p10k configs (the `p10k configure` wizard's too) color the
prompt with the terminal's 256 colors, which no theme changes. The shell
writes, for each of the 256, the theme's color with the same role (greys
between the background and the text, red → the error color, yellow and green
kept for state, blue and cyan → primary, purple and pink → tertiary), and
`assets/p10k.zsh` swaps them into the `POWERLEVEL9K_*` settings and
`my_git_formatter` in zsh's memory: `~/.p10k.zsh` stays as it is, and a new
theme maps from its values again (with `p10k reload` before the next prompt).
Dark/light also goes to `gsettings` (`color-scheme` and `gtk-theme`), which
browsers and GTK apps follow. The 16 terminal colors come from the palette (the
palettes bring their own); with the wallpaper, they are red, green, yellow,
blue etc. pulled a little toward the theme's hue, each one darkened (light
mode) or lightened (dark mode) until it stands out from the background by a
contrast of at least 5.5:1 (7:1 for the bright ones), so green, cyan and yellow
stay readable on a light terminal. In light mode kitty also becomes at least
90% opaque (a see-through light terminal lets the wallpaper grey it); your own
`background_opacity` in `kitty.conf` applies in dark mode, or in light mode
too when it is higher. The templates are in
`theme/AppTemplates.js`.
