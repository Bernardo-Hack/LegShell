# Launcher: how it works

The launcher is a single panel with several **sections** ("providers") behind
one search: apps, clipboard, emojis, media, notifications, hardware, settings,
shortcuts, files, commands and calculator.

UI names below are the English ones; the source strings in the code are in
Portuguese and go through `I18n.t` (`shell/config/I18n.qml`).

```
services/Launcher.qml      the state: open, tab, cursor, results, Hyprland submap
panels/AppLauncher.qml     the window: tabs, list, preview, footer, search, keys
launcher/
  Provider.qml             base of every section
  PagedProvider.qml        base of the sections with a page of controls (Hardware, Settings)
  PagePreview.qml          draws those sections' page
  PageRow.qml              frame of a focusable page row
  Binds.js                 reads the Hyprland binds (Shortcuts section)
  Calc.js                  the calculator and the unit conversions
  providers/               one section per file (XProvider.qml) + its preview (XPreview.qml)
  rows/                    the page row types
```

---

## 1. Opening, closing and the tabs

**Over IPC:**
`qs -c legshell ipc call launcher toggle | open | close | toggleSection <key> | openSection <key>`.

- `Super+Space` (in `hypr/legshell/shell.lua`) calls `toggle`: closed, it opens
  the launcher on All; open, it closes it, whatever the tab.
- Each other tab has a key there too (`Super+D` = Apps, `Super+V` = Paste...),
  which calls `toggleSection <key>`.
- `toggleSection` opens the launcher on that section. If it is already open
  **on it**, it closes, which is why one key both opens and closes. `"all"` (or
  an unknown name) is the All tab.
- The key text shown on the tab (the provider's `shortcut`) is only a label.
  The real key is in `shell.lua`: keep the two in sync.

**The Hyprland submap:** while the launcher is open, the shell puts Hyprland in
the `qs-launcher` submap (`hyprctl eval`), which only has the tab keys. The rest
of the keyboard (`Super`+arrows...) reaches the launcher instead of firing
binds. On close, things go back to normal. If the shell restarts with the
launcher open, it takes Hyprland out of the submap on startup. `Super+Esc` is
the emergency exit.

**Shared tabs:** providers with the same `tab` share one tab, with a header for
each part (`Launcher.tabInfo`):

| Tab | Providers | Key |
|---|---|---|
| Paste | Clipboard + Emojis | `Super+V` |
| Media | Players + App volume | `Super+A` |
| System | Hardware + Settings | `Super+X` |

`Super+Z` opens System with the cursor already on the Settings part
(`pendingProvider`).

**Tab order** is the order of the `providers` list in `services/Launcher.qml`.
All always comes first, and providers without a tab (`inTabs: false`) go at the
end.

---

## 2. Search and results

- The search text goes to `Launcher.text`.
- **Each provider has its own results binding** (`itemsFor(i)`, in an
  `Instantiator`). When one provider's data changes (a notification's "X min
  ago", the network rate, an app's volume), only that one searches again.
  `results` just joins the lists.
- **On the All tab:**
  - each provider comes with a header and only its first `maxInAll` items;
  - those with `allNeedsQuery` only show up once something is typed;
  - `maxInAll: 0` = only with its prefix;
  - `top` items (the calculator's result) come before everything else.
- **Prefixes:** a provider with a `prefix` answers alone, with all its items,
  when the text starts with it:

  | Prefix | Section | Example |
  |---|---|---|
  | `/` | Files | `/report` |
  | `?` | Shortcuts | `?volume`, or `?` alone for all of them |
  | `>` | Commands | `>htop` |

- **The ListView's list** is "flattened": headers (`header: true`) and items in
  a single list. The `ScriptModel` uses `objectProp: "key"` to recognize "the
  same item" across searches and not recreate the delegate needlessly. So every
  item needs a unique, stable `key`.

### Selection when the list changes

`AppLauncher` remembers **which** item is selected (by `key`), not just the
position:

- **Typed or switched tabs:** back to the first item.
- **Only the data changed** (clock, new notification, deleted item): the
  selection stays on the same item.
- **The item disappeared:** stays at the same position, which is now the next
  item.
- **The selection was "at the top"** (just opened and not moved): it stays at
  the top. A new clipboard copy doesn't push the cursor down.

The corrections are deferred (`Qt.callLater`) so they run after the ListView
has applied the new model.

---

## 3. The cursor and the pages

There is **one** cursor. It is either in the list (left) or, in the sections
with a page (Hardware and Settings), on a control of the selected item's page
(right). `Launcher.inPage` says where it is.

| Where | Keys |
|---|---|
| List | `↑`/`↓` move · `⏎` action · `⇧⏎` alternate action · `⇧←`/`⇧→` switch tabs · `⌦` deletes the item · `⇧⌦` twice within 3 s deletes everything in the section · `Ctrl+P` pins (Clipboard) |
| List → page | `→` or `⏎`, or the mouse over the page |
| Page | `↑`/`↓` pick the control · `←`/`→` adjust · `⏎` uses · `⌦` forgets |
| Page → list | `←` (on a control that doesn't adjust), `Esc`, or the mouse over the list |

- `Esc` goes back to the list, then clears the search, then closes.
- Picking another item, typing or switching tabs puts the cursor back in the
  list.
- A section's keys act on the item when the cursor is in the list and on the
  control when it is on the page, never on a control the cursor isn't on.
  Example: `⌦` on a Hardware category doesn't forget a Wi-Fi network.

**The mouse only moves the cursor when it really moves**
(`Launcher.pointerMoved`). When the content changes under a still pointer
(switched tabs, typed, the page grew), Qt also reports a "move" to whatever
ended up underneath. The position in the window is the same, and that report
is ignored.

**The pointer hides on open:** opened from the keyboard, the pointer would sit
still over the list, and the rows passing under it would get the hover. So a
`MouseArea` on top of everything (`BlankCursor`, no buttons) hides the pointer
until the first real move.

---

## 4. The window (`panels/AppLauncher.qml`)

```
┌───────────────────────────────────────────────────────┐
│ [All] [Apps Super+D] [Paste Super+V] ...    (tabs)    │
├────────────────────┬──────────────────────────────────┤
│ tab bar            │                                  │
│ (listBar)          │  preview of the selected item    │
│ item list          │  (provider.preview)              │
│                    │                                  │
├────────────────────┴──────────────────────────────────┤
│ key hints                                             │
│ search                                                │
└───────────────────────────────────────────────────────┘
```

**Size and position**
- The size is **fixed** (Settings → Panels → Launcher). Growing and shrinking
  with the content moved things under the mouse.
- `0` in the preferences = the default: 1040 wide and a 440 px list, which grow
  with the text size. The list takes `Preferences.launcherList`% of the width,
  and the preview gets the rest.
- Position: centered, near the top (away from the bar) or wherever it was
  dragged (`services/Placement.qml`). Always inside the screen.

**Tabs that fit any width**, in steps (`tabs.level`):

| Level | What each tab shows |
|---|---|
| 2 | name and key on all of them |
| 1 | names; the key only on the active tab |
| 0 | icons; name and key only on the active one |

The step is computed from each tab's measured widths, not the current one, to
avoid a loop. Whatever a tab hides shows up in a tooltip on hover (`tabTip`).
The tab row never goes past the panel's width: a row that is too wide would
stretch the whole layout (list, preview, hints) past the edge.

**Other details**
- The background dims the screen with alpha 0.15, below the blur rule's
  `ignore_alpha`, to darken without blurring. Clicking outside closes it.
- Each item's icon has a fixed 28×28 size. An icon squeezed by the layout gets
  drawn at 1 or 2 px, and SVGs with filters make Qt warn "requested buffer size
  is too big".
- The footer hints are cut with "…": fixed-width text there would also stretch
  the panel.
- With the password dialog (polkit) open, the launcher releases the keyboard.
  Something done from here, like changing the time, may ask for the password.

**Keys** go through a single `Keys.onPressed` on the search field, in this
order:
1. an open menu (`Launcher.menu`, a page's select);
2. the tab's own keys (`provider.handleKey`: `Ctrl+G` in Notifications);
3. the launcher's keys.

A regular key goes to the field and gets typed.

---

## 5. Provider: the base of a section

```qml
Provider {
    key: "mine"                  // fixed identifier (IPC, binds, tabInfo)
    name: I18n.t("Mine")         // name on the tab
    icon: "star"                 // Lucide icon for the tab
    shortcut: "Super+M"          // key label on the tab (the real key: shell.lua)

    function search(query, limit) {
        return [{ key: "mine:1", title: "Item", subtitle: "...", icon: "star" }];
    }
    function activate(item, alt) { /* ⏎; alt = Shift */ return false; }   // true = stay open
}
```

| Property | What for |
|---|---|
| `key`, `name`, `icon`, `shortcut` | identity and tab |
| `maxInAll` (5) | how many items on the All tab; `0` = only with the prefix |
| `inTabs` (true) | `false` = no tab of its own (calculator, shortcuts, files, commands) |
| `tab` | `"system"`, `"paste"`, `"media"`: shares a tab (see `tabInfo`) |
| `prefix` | `"/"`, `"?"`, `">"`: answers alone to that start |
| `top` | its items come before everything on the All tab |
| `allNeedsQuery` | on the All tab, only shows once something is typed |
| `preview` | preview `Component`; gets `property var entry` |
| `listBar` | `Component` for a bar above the list, while the tab is open; gets `provider` and is hidden while its `wanted` is false |
| `hint` | footer key hint; an item can bring its own (`item.hint`) |
| `canRemoveAll` | accepts `⇧⌦` twice |

| Function | When |
|---|---|
| `search(query, limit)` | on every text or data change. `limit` = how many will be shown (`-1` = all) |
| `activate(item, alt)` | `⏎` / `⇧⏎`. Returning `true` keeps the launcher open |
| `adjust(item, step)` | `←`/`→` on the item (Media: ±10 s) |
| `canWheel(item)` / `wheel(item, step)` | the mouse wheel over that row calls `wheel` (one step per notch) instead of scrolling the list (App volume: its volume; Media: the player's MPRIS volume, if it has one) |
| `navigate(item, step)` | `⇧↑`/`⇧↓` on the item (Media: previous/next track) |
| `remove(item)` | `⌦` |
| `pin(item)` | `Ctrl+P` |
| `removeAll()` | `⇧⌦` twice |
| `handleKey(event)` | any key with the tab open, before the launcher's; `true` = used |
| `normalize(text)` | helper: lowercase without accents (`"Configurações"` → `"configuracoes"`) |

**Item:** `{ key, title, subtitle?, icon? (Lucide), iconSource? (image), char? (emoji), hint?, ...whatever the section needs }`.

**Why `Scope` and not `QtObject`:** a provider can have children (`FileView`,
`Process`...).

**Creating a section:**
1. Create `launcher/providers/MineProvider.qml` starting with `Provider { ... }`.
2. Add it to the `providers` list in `services/Launcher.qml`, at the tab's
   position.
3. Optional: a key in `hypr/legshell/shell.lua`
   (`qs -c legshell ipc call launcher toggleSection mine`, also inside the
   `qs-launcher` submap), and a matching `shortcut`.

---

## 6. Sections with a page (`PagedProvider`)

Hardware and Settings. The list on the left holds the **categories**; the
preview is the category's **page**, a list of rows the cursor walks through.

```qml
PagedProvider {
    function search(query, limit) { return [{ key: "cat:a", title: "A", kind: "a" }]; }
    function rows(kind) { return [{ key: "a:vol", type: "audio", node: ... }]; }
    function useRow(row, alt) { ...; return true; }        // ⏎ on a row; false = closes the launcher
    function adjustRow(row, step) { ... }                  // ←/→ on a slider/number
    function forgetRow(row) { return false; }              // ⌦
    function setChoice(kind, value) { ... }                // an option picked in a "choice"
    function submitRow(row, text) { return ""; }           // text of an "input" row ("" = ok, else the error)
}
```

- **Rows carry structure, not live values.** The page reads straight from the
  service which devices exist and which is the default, as well as the volume
  and the speed. That way the list doesn't change every second, and a slider
  being dragged isn't recreated. `objectProp: "key"` keeps each row's delegate.
- **`↑`/`↓`** (`focusRow`) follow reading order. Rows with
  `half: "left" | "right"` sit side by side (a `Flow`) and are read left, then
  right.
- **`←`/`→`:**
  - on a *choice*, they move the option cursor (`focusOption`). Nothing changes
    until `⏎`, and past the edge they go to the neighboring choice;
  - on a slider or number, they adjust (`adjustRow`);
  - anywhere else, or at the left edge, `←` goes back to the list.
- **Holding** (`holding`): a control can take over the arrows for a while. On
  the Bar page, a chip picked up with `⇧⏎` gets the arrows in
  `moveHeld(row, dx, dy)` instead of the cursor.
- **`select`** (a choice with `style: "select"`): `⏎` opens the list. The
  launcher passes keys to the menu while it is open (`Launcher.menu`).
- **`input`:** `⏎` or a click edits; `⏎` again calls `submitRow`; `Esc` or
  `↑`/`↓` give up. Afterwards the search field takes the keyboard back.

### Row types (`rows/`)

| `type` | File | What it is |
|---|---|---|
| `label` | LabelRow | small title (not focusable) |
| `note` | NoteRow | explanation paragraph (not focusable) |
| `meters` | MetersRow | download/upload, graph of the last 60 s, details (not focusable) |
| `choice` | ChoiceRow / TilesRow / SelectRow | one option among a few: buttons, big tiles (`style: "tiles"`) or a dropdown (`style: "select"`) |
| `action` | ActionRow | icon, title and subtitle; `⏎` does something (connect, turn on...) |
| `audio` | AudioRow | a sound device: slider, mute, "in use" |
| `brightness` | BrightnessRow | a monitor: slider and presets |
| `temperature` | TemperatureRow | night light color |
| `time` | TimeRow | a time in 15 min steps (night light, automatic theme) |
| `input` | InputRow | text field (city, date) |
| `palette` | PaletteRow | a palette's name and color swatches |
| `wallpaper` | WallpaperRow | thumbnail and name |
| `font`, `fontsize` | FontRow, FontSizeRow | font name written in itself; text size |
| `radius`, `opacity` | RadiusRow, OpacityRow | corners; transparency (the slider shows transparency, the preferences store opacity) |
| `barorder` | BarOrderRow | a bar section with the widget chips (see below) |

`PageRow` is the frame of the focusable ones: highlighted when the cursor is on
it, and the mouse over it moves the cursor there, so there are never two
highlights. `RowHeader` is the icon and title above a control. `LevelControl`
is the slider with a percentage and an optional mute button.

---

## 7. The sections

| Section (`key`) | Tab | What it does | Keys |
|---|---|---|---|
| Apps (`apps`) | own, `Super+D` | installed `.desktop` files; remembers the most opened | `⏎` opens |
| Clipboard (`clipboard`) | Paste | pinned items (`Clipboard.pins`) and the cliphist history | `⏎` copies · `⇧⏎` pastes · `⌦` deletes · `Ctrl+P` pins · `⇧⌦`×2 deletes the history |
| Emojis (`emoji`) | Paste, `Super+.` | search by name/keyword, in English and Portuguese; recent ones first | `⏎` pastes · `⇧⏎` only copies |
| Media (`media`) | Media | MPRIS players and what they play | `⏎` play/pause · `⇧⏎` next · `←`/`→` ±10 s · wheel: volume ±5% · `⇧↑`/`⇧↓` track |
| App volume (`appvolume`) | Media | each app playing sound, with its own volume | `←`/`→` or the wheel ±5% · `⏎` mute |
| Notifications (`notifications`) | own, `Super+N` | the history | `⏎` default action · `⌦` dismisses · `⇧⌦`×2 all · `Ctrl+G` groups |
| Hardware (`hardware`) | System, `Super+X` | Audio, Brightness, Network, Bluetooth, Power | page |
| Settings (`settings`) | System, `Super+Z` | the shell's own settings | page |
| Shortcuts (`shortcuts`) | — (`?`) | Hyprland binds, with what each one does | read only |
| Files (`files`) | — (`/`) | home files by name (`fd`) | `⏎` opens · `⇧⏎` opens the folder |
| Commands (`commands`) | — (`>`) | runs a command; `>` alone lists the latest | `⏎` runs · `⇧⏎` the other way · `⌦` forgets |
| Calculator (`calc`) | — | a calculation or conversion typed on the All tab | `⏎` copies · `⇧⏎` pastes |

### Per-section details

**Apps**
- What the search compares (name, words, the rest, without accents) is built
  **once** per app list, not on every keystroke.
- Scoring: start of the name > word > contains > "fuzzy" (the letters in order:
  `ffx` → FireFoX), plus up to +20 for usage.
- Only the items shown look up their icon, because looking it up isn't free.
- Launches through `Run.desktop`: `uwsm` when it exists, and terminal apps in
  the chosen terminal.

**Clipboard**
- The list only has the first 100 characters. The preview asks cliphist for the
  full content on demand, only for the selected item (text up to 20k
  characters; an image decoded into a cache file, at most 1200×900).
- The preview only reloads for a **different** item: the list hands over a new
  copy of the same item on every data change.
- "Delete all" needs two presses within 3 s and keeps the pinned ones.

**Emojis**
- The data is `assets/emoji.json`, generated by `tools/gen-emoji.py` from
  Unicode's `emoji-test.txt` (list, order, groups) and CLDR's annotations
  (names and keywords per language). Skin-tone variants are left out.
- Each entry has `name` and `keywords` per language (`en`, `pt`): the search
  looks in all of them; the title and the keywords shown follow the shell's
  language. The subtitle is the Unicode group (`groupNames`).
- The search is prepared once for the ~1900 emojis. It keeps the last 24 used.

**Notifications**
- The button above the list (`NotificationsFilter`, via `listBar`) and
  `Ctrl+G` cycle the grouping: None → Time → App.
- By time: 15 min groups up to 1 h, hourly up to 6 h, then Today / Yesterday /
  This week / Older. The binding uses `Time.minute`, not `Time.date`, so the
  whole list isn't recomputed every second.
- Groups only on its own tab (`limit < 0`); on the All tab it shows the newest.
- The preview shows even with an empty list, to give access to Do not disturb.

**Hardware**
- The categories have extra search words and the device names (searching for
  a headset's name finds the right category). The extra words are in
  Portuguese and English (`som`/`volume`, `bateria`/`battery`...).
- `⏎` keeps the launcher open so you can change several things in a row. The
  exception is whatever opens a terminal (Network → Advanced settings: `nmtui`).
- **Network:** each Wi-Fi network is a `section` row (`openNets`, reset when
  the launcher closes; the connected one starts open) followed by its options
  (`networkOptions()`). A protected new network's password is an `input` row
  with `password: true` (`InputRow` hides it, with the eye to show it);
  `submitRow` calls `connectWithPsk`, and `Network.connectionFailed` on that
  network (`connectingTo`) puts the reason in the row's `error`. Per-network
  autoconnect isn't in Quickshell.Networking: `Network.autoconnect` reads it
  with `nmcli` when the page opens, and `setAutoconnect` writes it.
- **Audio / Brightness:** each device or monitor is its own row (`half`, or
  `third` from three on: `sized()`), drawn as a card with a `LevelRing`. The
  sound cards and their profiles come from `services/AudioCards.qml` (`pactl`,
  read while the Áudio page is open and on every card event); a device's card
  is `AudioCards.cardOf(node)` (the node's `device.id` = the card's
  `object.id`). `⏎` on the device in use emits `selectRequested` to open its
  profile menu.
- **Opening on an item:** `Launcher.showItem(section, itemKey)` /
  `toggleItem(...)` open the launcher with that item selected, so its page shows
  (the bar's network icon: `toggleItem("hardware", "settings:network")`).
- The Bluetooth and Wi-Fi scans only run with the launcher open, because they
  tie up the radio and drain battery.
- It uses `Brightness`, `NightLight` and `Idle` when it is created, at startup.
  Those singletons only exist when something uses them, and they need to run
  from the start: the brightness IPC, the night light's automatic mode and
  `hypridle.conf`.

**Settings**
- **Categories:** Appearance, Panels, Wallpaper, Weather, Applications,
  Language & time.
- **Files:** `SettingsProvider.qml` has the list, the Wallpaper, Weather,
  Applications and LegShell pages, and hands each row to its page. The
  bigger pages are their own files, each with its rows and what its rows do
  (`useRow`, `setChoice`, `submitRow`: true / an answer when the row is
  theirs): `SettingsPanels.qml` (bar, dock, positions), `SettingsLook.qml`
  (colors, palettes, theme, font) and `SettingsTime.qml` (language, date and
  time).
- **Rows side by side:** `half: "left"/"right"` puts two rows in a line,
  `third: true` three (the bar's widget sections); `←/→` cross from one to the
  next. A choice with more than two options is drawn as a select
  (`PagedProvider.isSelect`) unless it says `style: "pills"` or `"tiles"`. A
  row with `info` shows an (i) after its title, with the text on hover
  (`components/WindowTip.qml`).
- **Collapsible sections:** `PagedProvider.sectioned([{ name, icon, title,
  subtitle, startOpen, rows: () => [...] }])` makes one `section` row per
  entry followed by its rows when open. Which are open is `openSections`,
  reset when the launcher closes (then only the `startOpen` ones are).
- **Panels:** `panelsRows()` is one section per panel (Bar, Dock,
  Notifications, OSD, Launcher), all closed.
- **Appearance:** `themeRows()` is three sections: Cores (`colorRows()`,
  open), Tema (`lookRows()`) and Fonte (`fontRows()`).
- **LegShell page:** `services/Updates.qml` reads the repo (the git clone the
  shell's folder links into), `CHANGELOG.md` (one entry per `## `; its `### `
  headings become bold lines) and, when the page opens, `git fetch` +
  `rev-list HEAD...@{upstream}`. The changelog and the incoming commits are
  `markdown` rows (`MarkdownRow`, Qt's Markdown text, not focusable).
- **Input completion:** an `input` row with `completes: true` sends `Tab` to
  `completeRow(row, text)`; the provider answers with `completed(key, text)`
  (Wallpaper → Add a folder: `find` lists the folder, the hint shows the
  choices).
- **Audio:** Saída (open), Entrada and Placas desligadas are sections too.
- **Bar:**
  - the **Editing** selector picks the monitor (`shownBarScreen`; `""` = the
    focused one, marked "(current)") then **Style** and the **Bar enabled** switch (an action row with `toggle`);
  - **Position** (top or bottom;
    left and right too for merged: `Preferences.barPositionsOf`), and the
    `barorder` rows: three (Left, Center, Right), or two for a merged bar
    (Start, End: `Preferences.barSectionsOf`). Chips are dragged with the mouse (`draggedWidget`/`dropTarget`; a
    copy of the chip follows the mouse over the whole window) or picked up with
    `⇧⏎` and moved with the arrows (`heldWidget`/`moveHeld`). A click or `⏎`
    turns them on/off;
  - then **Restore the default order** and **Use these widgets on the other monitors**;
  - the **Dock** section (`dockRows()`) is the same on every monitor.
- **Language & time:** changing the computer's clock asks for the administrator
  password. Choices only apply on `⏎` or a click, so moving the cursor across
  them is safe.

**Shortcuts** (`Binds.js`)
- `hyprctl binds` won't do: with the Lua config it only says `exec_cmd #6`,
  not **what** runs. So the section reads the files (`legshell/shell.lua`,
  `user/binds.lua`) and understands what they use:
  - string variables (local or from `user/variables.lua`, including
    `X = X or "default"` and long strings `[[...]]`);
  - an app launched through `LAUNCH` (`uwsm app -- ` or the `sh -c` wrapper
    that checks for uwsm) shows as "Abrir <app>";
  - `MONITOR1`, `MONITOR2`… computed in `user/variables.lua` (anything but a
    plain string, like `hl.get_monitors()`'s result): the connected screens,
    left to right (`monitorNames`, from `Quickshell.screens`), reparsed when
    they change;
  - `..`, `digitCode(n)` and a table with a `for ... ipairs` loop (its rows
    may end with a `--` comment);
  - an `hl.bind(` call split over several lines (joined until its
    parentheses close; `--` comments inside it are dropped);
  - the `-- comment` above each group, which gives the **group name**, and the
    `---- SECTION ----` lines.
- Binds inside `hl.define_submap` are skipped, because they repeat the normal
  ones.
- **Don't delete the group comments in those files:** the Shortcuts section
  uses them.
- Rereads by itself when a file changes (`FileView` with `watchChanges`).

**Files**
- Runs `fd` in the background, with a debounce so "repo" doesn't become four
  searches. Starts at 2 letters.
- Skips hidden files and whatever `.gitignore` files exclude.
- `search()` returns what the last search found, and the list updates itself
  when the next one finishes.

**Commands**
- `>htop` runs in a terminal that stays open at the end. `>!cmd` runs in the
  background.
- Keeps the last 30 in `<state>/commands.json`.

**Calculator** (`Calc.js`)
- Its own parser, no `eval()`, only numbers and math.
- Math: `12*7+3`, `2^10`, `1,5 + 2`, `7 x 8`, `15% of 80` → 12,
  `100 + 10%` → 110, `sqrt`, `sin`, `cos`, `log`, `pi`. Portuguese words work
  too (`15% de 80`, `raiz`).
- Conversions: `10 km in mi`, `30 °C to F`, `2 GB to MB`, `100 km/h to mph`
  (also `em`/`para`).
- Reads comma and dot as decimal or thousands separator from context
  (`1.234,5` and `1,234.5`). A number alone isn't a calculation.
- Shows the result in the language's format and copies it without a thousands
  separator.

---

## 8. Previews

Each provider can have a `preview`, a component that gets
`property var entry` (the selected item). The `Loader` creates the component and
a `Binding` hands over the current item.

- **Apps, Emojis and Files:** big icon or image, name and details. For files, a
  `stat` per selected file shows size and date.
- **Clipboard:** the full content (section 7).
- **Media:** cover, title/artist/album, draggable progress, controls, the
  player's volume and the `cava` spectrum. `cava` only runs with the preview on
  screen and something playing.
- **Notifications:** Do not disturb, clear all and the selected one's full
  card, with the app's action buttons.
- **Hardware and Settings:** the page (`PagePreview`).

The preview takes the space the list **leaves**, not what its content wants.
Without that, a wide page pushes the panel past the right edge.
