# Bar: how it works

The code lives in `shell/bar/`:

```
bar/
  Bar.qml           one window per monitor, with the 3 sections
  BarChunk.qml      a piece of a section: one widget, or small icons sharing one capsule
  BarWidget.qml     one widget by name ("clock", "tray"...): the Loader for each
  parts/            bar-only parts: BarItem, Capsule, BarTip, MarqueeText
  popups/           cards that open from a widget: BarPopup, CalendarPopup, ClockPopup
  widgets/          the widgets
```

Parts that other panels use too (`Icon`, `IconButton`, `PopupMenu`,
`AnchoredPopup`...) live in `shell/components/`. `bar/` imports `components/`,
never the other way around. The `parts/` and `popups/` subfolders exist to avoid
a module cycle: `qs.bar` imports `qs.bar.widgets`, and the widgets import
`qs.bar.parts` and `qs.bar.popups`.

---

## 1. From monitor to widget

```
Bar.qml  (Variants: one PanelWindow per monitor with the bar on)
 └─ BarSection ×3: left · center · right  (Preferences.barLayoutOf(monitor))
    or, merged: BarSection left · DockApps · BarSection right
     └─ BarChunk  (each widget alone, or a run of small icons together)
         └─ BarWidget  (Loader: creates the widget by name, if it is on)
             └─ widgets/Clock.qml, widgets/Tray.qml, ...
```

### Bar.qml

- A `Variants` over `Quickshell.screens`, filtered by
  `Preferences.barShown(name)`. Turning the bar off on a monitor destroys its
  window.
- `merged` comes from `Preferences.barStyleOf(name)` ("classic" or "merged"),
  `edge` from `Preferences.barPositionOf(name)`: top / bottom, and left / right
  for a merged bar. The window anchors to that edge and spans the other side;
  `thickness` is `Theme.bar.heightOf(name)` (a merged bar is thicker:
  `Theme.bar.mergedHeight`, from the dock's icon size), plus the theme's
  border (`Theme.bar.border`), drawn only on the inner edge. The layout's
  `Loader` leaves that border out (`inner` = `thickness` minus it), so the
  items have the same room on both sides of them.
- The window tells what hangs from it which way to open: `atBottom` (upward)
  and `popupSide` ("right" for a bar at the left, "left" at the right, "" for
  the others). Popups, the tray menu and the tooltip read them from
  `QsWindow.window` (`AnchoredPopup.sideways`).
- A `Loader` picks the layout: **classic** = three `BarSection`s (left,
  center, right); **merged** = two `BarSection`s at the ends and
  `components/DockApps.qml` (the dock's apps, shared with the dock) between
  them. The apps sit centered on the bar, pushed aside by the ends when they
  don't fit there, and their `cell` shrinks when there are more apps than
  room. For a merged bar `barLayoutOf` already gives the center section's
  widgets at the end of `left` (and `center` empty).
- The window is transparent. The background is a `Surface` (the theme's color,
  outline and texture) inside it, because that is the only way to round just
  the corners away from the screen edge. Its negative margins push the outline
  off the window on every side but the inner one, so only that side shows it.
- `chunks(section)` splits a section's widget list into pieces. "Groupable"
  icons (`keepawake`, `notifications`, `network`, `volume`) that sit next to
  each other become a single piece and share a capsule.
- Each bar has its own tooltip window (`components/WindowTip.qml`).

### BarSection.qml

A `GridLayout` with the chunks of one section (`bar.chunks(name)`): a row, or
a column when the bar stands at a side (`bar.vertical`). A separate file:
an inline component isn't seen from inside the `Component`s the `Loader`
uses.

### BarChunk.qml

A `Capsule` (transparent when not grouped) with one `BarWidget` per name.
`wanted` is true while any of its widgets wants to show, and the bar hides the
whole piece when none does.

### BarWidget.qml

A `Loader` with one `Component` per widget name (the map in `sourceComponent`:
`stats`, `workspaces`, `window`, `date`, `launcher`, `clock`, `privacy`, `media`,
`tray`, `keepawake`, `notifications`, `network`, `volume`, `power`). The
`launcher` and `power` buttons are `IconButton`s defined right there; the rest
come from `widgets/`.

- `on`: the widget is turned on for this monitor (`Preferences.barWidget`).
  When off, it is not even created (`active: on`).
- `wanted`: read from the widget itself (`item.wanted`). A widget with nothing
  to show (no player, no tray icons) says so here.
- `visible: wanted`. **Don't** use the widget's own `visible` for this: inside
  something hidden, `visible` always reads `false`, and the widget would never
  show up again. Hence the separate `wanted` property.
- `BarTip { text: item.tip }`: every widget's floating tooltip comes from its
  `tip` property.

### Per-monitor preferences

All in `shell/config/Preferences.qml`, in the `barScreens` JSON:

```json
{ "DP-3": { "hidden": false, "style": "merged",
            "position": "bottom", "off": ["tray"],
            "layout": { "left": [...], "center": [...], "right": [...] },
            "merged": { "position": "left", "off": [], "layout": {...} } } }
```

- `hidden` and `style` are the monitor's. Each style keeps its own
  `position`, `off` and `layout`: the classic bar's at the monitor's level,
  the merged bar's under `merged`. `barSettings(monitor)` gives the ones of
  the style in use (`barStyleEntry(entry, style)`), and every getter and
  setter goes through it (`editBarSettings`).
- A monitor with no `merged` yet: its merged bar shows the classic one's
  settings (the middle section folded into the first). While the classic
  order is the default, the merged bar shows its own default order instead.
  Its first change copies them under `merged`, and from then on the two are
  apart.
- It only stores what differs from the default (`saveBarScreens` cleans up the
  rest). A new monitor starts with `defaultBarLayouts`: one default order per
  style (`classic` and `merged`, whose middle section stays empty). A `merged`
  entry stays even when all-default: it means "its own settings", no longer
  the classic one's. Older files with a side position at the monitor's level get it moved
  under `merged` on the next save.
- Functions: `barShown`, `barStyleOf`, `barPositionOf`, `barPositionsOf`,
  `barSectionsOf`, `barHasApps`, `barLayoutOf`, `barWidget`,
  `setBarShown`, `setBarStyle`, `setBarPosition`, `setBarWidget`,
  `moveBarWidget(monitor, widget, section, index)`, `resetBarLayout`,
  `copyBarLayout`.
- The same ones over IPC, for example
  `qs -c legshell ipc call preferences setBarWidget DP-3 tray false`.
- The UI for all this is the launcher's **Settings → Panels** page (Bar section) (see
  [launcher.md](launcher.md), "Bar").

---

## 2. Parts (`parts/`)

| Part | What it is |
|---|---|
| `BarItem` | Clickable item: icon and optional text. Icon only becomes a round button; with text it becomes a pill. Signals `clicked(mouse)` and `scrolled(steps)`. The base of volume, network and the like. |
| `Capsule` | Pill with a background that groups items side by side (a `GridLayout` inside: a row, or a column on a side bar). With `clickable: true`, it gets tinted on hover and shows the hand cursor. |
| `BarTip` | A `HoverHandler` that shows the `text` tooltip while the mouse is over it (`""` = no tooltip). Inner items, such as a tray icon or a workspace, can have their own. |
| `MarqueeText` | One line of text up to `maxWidth`. If it doesn't fit, it is cut with "…", or scrolls from side to side while `scrolling` is true. |

**Wheel scrolling:** `BarItem`, `Workspaces` and `MediaPlayer` use
`components/WheelStep.qml`, which accumulates `angleDelta` and counts one step
every 120. That way a touchpad, which sends many small deltas, doesn't jump ten
steps at once.

---

## 3. The floating tooltip

```
BarTip (in the widget) ──show/hide──▶ services/Tooltip.qml (singleton) ◀── WindowTip (one per bar)
```

- `Tooltip` holds the current item and text. It opens after 500 ms of hovering
  and closes 300 ms after leaving, so it doesn't flicker when going from one
  widget to the next.
- Each bar has a `WindowTip` (`components/WindowTip.qml`, a `PopupWindow`; the
  dock and the launcher use it too), which only shows when the `Tooltip` item
  is on it (`item.QsWindow.window === bar`). When the widget
  changes, it closes and reopens at the new spot.
- The tooltip's window never lies over the widget: towards it, the room
  around the box is only the gap, not the shadow room
  (`PopupPlace.tipPads`). Hyprland puts the mouse on a popup that covers it
  as soon as it maps, whatever its input mask, so with a shadow the widget lost
  the hover the moment its tooltip showed. It takes clicks only on its box,
  fades in and wraps lines from 420 px.
- Opening a bar popup (calendar, clock, tray menu) hides the tooltip:
  `AnchoredPopup` calls `Tooltip.popupOpened`.

---

## 4. Popups (`popups/`)

### BarPopup

The card that opens from a widget: the date's calendar and the clock panel.
Underneath it is an `AnchoredPopup` (`components/`), which handles the anchor,
the grab (clicking outside or Esc closes it) and the animation.

```qml
Capsule { id: capsule; clickable: true; onClicked: popup.toggle(capsule) }
BarPopup {
    id: popup
    onKeyPressed: event => { ...; event.accepted = true }   // keys besides Esc
    ColumnLayout { ... }                                    // the content
}
```

- Opens away from the bar's edge (`upward` reads the window's `atBottom`,
  `sideways` its `popupSide`: beside the item, going down from its top).
- **Size:** the card follows the content's size, **animated** (switching pages
  in the clock). The window doesn't follow frame by frame, because resizing a
  popup window every frame stutters. It only grows, up to the largest size
  shown since it opened, and the card resizes inside it. The empty part is
  transparent and lets clicks through (`mask`).
- On opening, the initial size is not animated. The pages' content is created
  on open (Loaders), and its size arrives a moment later.

### CalendarPopup

The month of the bar's date.

- `‹`/`›`, the wheel or `←`/`→` change the month; clicking the month name or
  `Home` goes back to today.
- The grid always has 42 days (6 weeks) and starts on the week of the 1st.
  Names follow the UI language, with Sunday first.
- It lives in `popups/` and not in `widgets/` on purpose: next to
  `widgets/Date.qml`, the name `Date` would refer to that widget and shadow
  JavaScript's `Date`.

### ClockPopup

The clock panel, in three pages:

- **Clock**: analog face, time, date, UTC offset and the weather
  (Settings → Weather).
- **Timer**: presets, −/+ one minute, start, pause and reset. At the end there
  is a notification and the alarm sound (`services/Timers.qml`).
- **Stopwatch**: with laps.

Keys: `Tab` or `1` `2` `3` switch pages, space starts/pauses, `r` resets, `l`
marks a lap, `↑`/`↓` add ±1 min to a stopped timer.

The timer and the stopwatch keep running with the panel closed, and the bar
shows them. Details:

- **On open:** with a timer running, it opens on the timer's page, unless the
  stopwatch is the one in use.
- **Page switch:** the content fades out, the page switches, `BarPopup`
  animates the size and the content fades back in.
- **Pages only exist while the panel is open on them.** Each monitor has its
  own copy of the panel, and a hidden page would keep updating its bindings
  (timer text, ring, hundredths) in every copy.
- **Hands:** always turn clockwise (59 s → 0 s moves forward instead of back).
- **Digits:** `font.features: { "tnum": 1 }` gives every digit the same width,
  so the text doesn't jitter.

---

## 5. The widgets (`widgets/`)

Conventions for every widget:

- `readonly property string tip`: the floating tooltip text.
- `readonly property bool wanted`: only on those that hide when they have
  nothing to show.
- Launch programs with `Run.app([...])` or `Run.terminal([...])`
  (`services/Run.qml`). They go through `uwsm app --` when it exists, and each
  program becomes its own systemd unit, which lets it survive a shell restart.

| Widget (name) | Shows | Actions |
|---|---|---|
| `SystemStats` (`stats`) | CPU, GPU and RAM usage; red above the limit | — |
| `Workspaces` (`workspaces`) | **this** monitor's workspaces; long pill = active | click goes there; wheel = next/previous |
| `ActiveWindow` (`window`) | focused window's icon and title; a long title scrolls on hover | — |
| `Date` (`date`) | the date | click opens the calendar |
| `launcher` | button (in `BarWidget.qml`) | opens the launcher |
| `Clock` (`clock`) | the time, and a running timer/stopwatch (paused = dimmed) | click opens the clock panel |
| `PrivacyIndicator` (`privacy`) | red microphone, camera and screen-share icons, with the app | clicking the microphone opens pavucontrol's Recording tab |
| `MediaPlayer` (`media`) | play/pause and the cover spinning like a record, with progress on the rim | see below |
| `Tray` (`tray`) | tray icons | click opens; right = menu; middle = secondary action |
| `KeepAwake` (`keepawake`) | a cup, only while "Keep awake" is on | click turns it off |
| `NotificationBell` (`notifications`) | how many notifications are in the history | click opens the Notifications tab; right = Do not disturb |
| `NetworkIndicator` (`network`) | cable / Wi-Fi strength / disconnected | click opens the launcher on Sistema → Rede (`Launcher.toggleItem`); again closes it |
| `Volume` (`volume`) | default output volume | wheel = ±5%; click = mute; right = pavucontrol |
| `power` | button (in `BarWidget.qml`) | session menu |

### Standing up (a bar at a side)

`BarWidget` passes `vertical` to the widget when the widget has that property
(a `Binding` with `when`), and `BarChunk` / `Capsule` / `BarItem` have it too:

- `Capsule` and `BarItem` lay out with a `GridLayout` whose `flow` turns into
  a column; `Capsule` centers each child (`Layout.alignment`) so narrow items
  sit in the middle of the column. `BarItem` puts its text under the icon, in
  the small font.
- Compact forms: `Clock` = "hh\nmm" (no seconds, no clock icon, a running
  timer shows only its icon); `Date` = the day; `Workspaces` = tall pills;
  `SystemStats` = each value under its icon; `ActiveWindow` = the icon only (a
  generic one when the app has none); `MediaPlayer` = the record only;
  `PrivacyIndicator` = the icons only. The full text stays in each `tip`.

### Non-obvious details

**Workspaces**
- Only the bar's monitor ones (`Hyprland.monitorFor(screen)`): numbered ones
  first, in order, then named ones.
- Hyprland 0.57 doesn't send an `id` for named workspaces (`name:gaming`) or
  special ones, and Quickshell gives both `-1`. Special ones are filtered out by
  name, not by `id > 0`, otherwise the named ones would disappear too.
- To go to a workspace: `Hyprland.dispatch` with the Lua dispatcher
  (`hl.dsp.focus({ workspace = "name" })`), not `ws.activate()`. That one sends
  `workspace 2`, which the Lua config rejects, and for a named one it would use
  id `-1`.
- Color priority: urgent > active > hover > has windows > empty. The click area
  is bigger than the pill, which is only 8 px.

**ActiveWindow**
- Uses the Wayland toplevel protocol (`ToplevelManager.activeToplevel`), not
  `Hyprland.activeToplevel`. That one is only filled on the **first** focus
  event, and after every reload the bar would stay empty until you switched
  windows.
- The icon goes from the `appId` to the `.desktop` file and from there to the
  icon name.

**MediaPlayer**
- Click = play/pause; right = next; middle = previous; wheel = ±5 s;
  `Shift`+wheel = next/previous track.
- **The record spins with a Timer**, 10 steps per second (6° per step, one turn
  every 6 s), not with a 60 fps animation. Each step redraws the whole bar on
  every monitor. Measured with music playing, shell CPU, 2 monitors:

  | How | CPU |
  |---|---|
  | 60 fps | 7.3% |
  | 20 steps/s | 4% |
  | 10 steps/s | 2.5% |
  | stopped | 0.8% |

  When paused, the record stops where it is, and the Timer only runs while the
  widget is visible.
- **The progress arc** doesn't spin with the record. MPRIS doesn't announce
  when the position moves, so a 1 s Timer calls `positionChanged()` while
  playing.
- **Shift:** the bar never has keyboard focus, and on Wayland only the focused
  window knows about Shift. Qt would always say "no". So the widget asks
  Hyprland (`hyprctl eval` with `hl.is_key_down`), which returns the answer as
  an error message: `error: true` / `error: false`. Wheel steps wait for the
  answer in `pendingSteps`.
- **Changing tracks with the wheel:** one track per scroll, then a short pause,
  so a fast spin (or a touchpad gesture) doesn't skip several songs.
- **The cover** is decoded at the size it is shown (×2 for HiDPI) with
  `cache: false`, because some players reuse the same file name for the new
  cover.

**Tray**
- A single `PopupMenu` for every icon, with the apps' menus (they come over
  D-Bus) in the shell's style. Opens below (or above) the clicked icon.

**SystemStats**
- Numbers use `padStart(2, "0")`, so the width doesn't change from 9% to 10%.
  The font has equal-width digits.

**PrivacyIndicator**
- Through PipeWire the shell knows who is recording. Apps that open the device
  directly (Discord, Chrome...) show up without a name.

---

## 6. Redraw cost (important)

Any visual change inside a bar window redraws **the whole bar**, on every
monitor, which costs about 0.16% CPU per frame per second. So:

- **Motion that is always on:** a slow Timer (the record: 10/s; the clock:
  1/s).
- **Smooth animation (60 fps):** only briefly or on hover. `MarqueeText` only
  scrolls with the mouse over it: always scrolling, it would cost about 7% CPU
  with two monitors.
- **Measuring:** `top -p $(pgrep -f "qs -c legshell")` with and without the
  widget, with no shell reloads in between, which skew the numbers.

---

## 7. Creating a new widget

1. Create `shell/bar/widgets/MyWidget.qml`, with a `BarItem`, a `Capsule` or
   whatever it needs, plus `readonly property string tip` (and `wanted`, if it
   sometimes hides).
2. In `shell/bar/BarWidget.qml`, add a `Component` for it to the name map.
3. In `shell/config/Preferences.qml`, put the name in a section of both
   `defaultBarLayouts` (`classic` and `merged`). `barWidgets`, the list of
   valid names, is derived from the classic one.
4. In `shell/launcher/providers/SettingsPanels.qml`, give it a name and an
   icon in `barWidgetInfo` (the chips in Settings → Panels → Bar).
5. If it is a small icon that should share a capsule with its neighbors, add
   its name to `groupable` in `Bar.qml`.
6. Keep the redraw cost in mind (section 6).
