pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import qs.theme
import "Sun.js" as Sun

// Automatic light / dark theme (Configurações → Aparência → Modo: Automático):
// light by day, dark by night. "Day" is either
//   "sun"   sunrise → sunset at the weather city (Configurações → Clima),
//           computed here (Sun.js, no internet); no city → the fixed hours
//   "time"  fixed hours (lightAt → darkAt, e.g. 07:00 → 19:00)
// It sets ColorScheme.settings.mode (the rest of the shell and the apps follow
// it as if changed by hand). Checked every minute.
//
// Its own file (autotheme.json), not theme.json: picking "Escuro" by hand
// writes this one (auto off) AND theme.json (the mode) — two properties of
// the same file in a row can lose the second.
Singleton {
    id: root

    readonly property alias settings: adapter

    // When we last wrote the file: its change notice right after is our own
    // write, and re-reading it then can undo a change made in between (two
    // ± clicks in a row) — same guard as Preferences
    property real lastWrite: 0

    FileView {
        path: Quickshell.statePath("autotheme.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: if (Date.now() - root.lastWrite > 1000) reload()
        onAdapterUpdated: {
            root.lastWrite = Date.now();
            writeAdapter();
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) writeAdapter();
        }

        JsonAdapter {
            id: adapter
            property string mode: "off"         // "off" | "sun" | "time"
            property int lightAt: 7 * 60        // minutes after midnight (07:00)
            property int darkAt: 19 * 60        // (19:00)
        }
    }

    readonly property bool enabled: settings.mode !== "off"
    readonly property var place: Preferences.weatherPlace
    // "sun" without a city: the fixed hours
    readonly property bool usingSun: settings.mode === "sun" && place !== null

    // Today's light hours, in minutes after midnight: { from, to }
    readonly property var today: {
        void now;   // recomputed with the clock (a new day: new sun times)
        if (usingSun) {
            const t = Sun.times(new Date(), place.lat, place.lon);
            if (t) return { from: minutesOf(t.sunrise), to: minutesOf(t.sunset) };
            // Polar day / night (no sunrise that day): the fixed hours
        }
        return { from: settings.lightAt, to: settings.darkAt };
    }

    property int now: minutesOf(new Date())
    function minutesOf(date): int { return date.getHours() * 60 + date.getMinutes(); }

    // from → to, possibly crossing midnight
    function isDay(minutes: int): bool {
        const a = today.from, b = today.to;
        return a <= b ? (minutes >= a && minutes < b) : (minutes >= a || minutes < b);
    }
    readonly property string wanted: isDay(now) ? "light" : "dark"

    function apply() {
        if (enabled && ColorScheme.settings.mode !== wanted) ColorScheme.settings.mode = wanted;
    }
    onWantedChanged: apply()
    onEnabledChanged: apply()

    Timer {
        interval: 60000
        running: root.enabled
        repeat: true
        onTriggered: root.now = root.minutesOf(new Date())
    }
    // Back from suspend: the minute timer may be far behind
    Connections {
        target: Time
        function onDateChanged() {
            const m = root.minutesOf(new Date());
            if (Math.abs(m - root.now) > 2) root.now = m;
        }
    }

    Component.onCompleted: apply()

    // ===== Actions =====
    // "dark" | "light" by hand (auto off) | "auto" (back to sun / time)
    function setMode(value: string) {
        if (value === "auto") {
            if (!enabled) settings.mode = place ? "sun" : "time";
            return;
        }
        settings.mode = "off";
        ColorScheme.settings.mode = value;
    }
    function setKind(kind: string) {
        if (kind === "sun" || kind === "time") settings.mode = kind;
    }
    // which = "lightAt" | "darkAt"; 15-minute steps, wrapping around midnight
    function changeTime(which: string, step: int) {
        settings[which] = ((settings[which] + step * 15) % 1440 + 1440) % 1440;
    }
    // 390 → "06:30"
    function formatTime(minutes: int): string {
        const pad = n => String(n).padStart(2, "0");
        return `${pad(Math.floor(minutes / 60) % 24)}:${pad(minutes % 60)}`;
    }
}
