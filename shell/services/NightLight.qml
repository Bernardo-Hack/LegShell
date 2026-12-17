pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
import "../config/TimeUtil.js" as TimeUtil

// Night light: makes the screen warmer (less blue) through hyprsunset,
// Hyprland's own tool (it changes the color matrix of every monitor).
//
// Modes (settings.mode):
//   "off"   never
//   "on"    always, until turned off
//   "auto"  only inside the schedule (e.g. 18:30 → 06:30, crossing midnight)
//
// hyprsunset runs as a child of the shell while the night light is active and
// is stopped when it isn't (stopping it brings the normal colors back). The
// temperature changes live, through its socket: hyprctl hyprsunset temperature N
// At the top of the scale (maxTemperature, "neutral") nothing needs changing,
// so hyprsunset isn't run at all: the colors are exactly the normal ones.
//
// Settings live in ~/.local/state/quickshell/by-shell/<id>/nightlight.json.
Singleton {
    id: root

    // ===== Settings (persistent) =====
    readonly property alias settings: adapter

    // (JsonStore: saved on every change, without re-reading our own write —
    // quick ± clicks on the times used to undo each other)
    JsonStore {
        path: Quickshell.statePath("nightlight.json")
        onLoaded: root.loaded = true
        onLoadFailed: root.loaded = true

        JsonAdapter {
            id: adapter
            property string mode: "off"        // "off" | "on" | "auto"
            property int temperature: 4500     // Kelvin: lower = warmer
            property int start: 18 * 60 + 30   // minutes after midnight (18:30)
            property int end: 6 * 60 + 30      // (06:30)
        }
    }

    readonly property int minTemperature: 2500
    readonly property int maxTemperature: 6500   // neutral: no color change
    readonly property bool neutral: settings.temperature >= maxTemperature

    // ===== Is it on right now? =====
    // Minutes after midnight, from the shell's clock: switches right on the
    // minute, no timer of its own
    readonly property int now: Time.minutes

    // The schedule can cross midnight (18:30 → 06:30): then it's "after start OR before end".
    function inSchedule(minutes: int): bool {
        return TimeUtil.inRange(minutes, settings.start, settings.end);
    }

    readonly property bool active: settings.mode === "on"
        || (settings.mode === "auto" && inSchedule(now))

    // ===== hyprsunset ===== (a required package: docs/install.md §1)
    // Started only once the file is read: its values arrive one at a time,
    // "mode" before "temperature", so on a start or a reload it used to run
    // with the default temperature. The socket's correction right after came
    // before hyprsunset was listening, and got lost
    property bool loaded: false

    Process {
        id: sunset
        running: root.loaded && root.active && !root.neutral
        // The starting temperature; later changes go through the socket (below).
        command: ["hyprsunset", "--temperature", `${root.settings.temperature}`]
    }

    // Slider dragged: send only the last value after a short pause.
    Timer {
        id: applyDelay
        interval: 150
        onTriggered: {
            if (sunset.running)
                Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", `${root.settings.temperature}`]);
        }
    }

    Connections {
        target: adapter
        function onTemperatureChanged() { applyDelay.restart(); }
    }

    // ===== Actions =====
    function setMode(mode: string) {
        if (["off", "on", "auto"].includes(mode)) settings.mode = mode;
    }

    // Desligada → Ligada → Automática → Desligada
    function cycleMode() {
        const order = ["off", "on", "auto"];
        settings.mode = order[(order.indexOf(settings.mode) + 1) % order.length];
    }

    function setTemperature(kelvin: real) {
        settings.temperature = Math.round(Math.max(minTemperature, Math.min(maxTemperature, kelvin)) / 50) * 50;
    }

    function changeTemperature(step: int) {
        setTemperature(settings.temperature + step * 250);
    }
    // +1 = warmer (the launcher's bar grows towards warm: ← neutral, → warm)
    function changeWarmth(step: int) {
        changeTemperature(-step);
    }

    // which = "start" | "end"; step in 15-minute units, wrapping around midnight
    function changeTime(which: string, step: int) {
        settings[which] = TimeUtil.stepMinutes(settings[which], step);
    }

    // 390 → "06:30"
    function formatTime(minutes: int): string { return TimeUtil.formatMinutes(minutes); }

    // Text for the UI: "Desligada", "Ligada", "Automática · ativa até 06:30"...
    readonly property string modeName: I18n.t(({ off: "Desligada", on: "Ligada", auto: "Automática" })[settings.mode] ?? "")
    readonly property string status: {
        if (settings.mode !== "auto") return modeName;
        return active ? I18n.t("Automática · ativa até %1", formatTime(settings.end))
                      : I18n.t("Automática · começa às %1", formatTime(settings.start));
    }

    // qs -c legshell ipc call nightlight setMode on|off|auto | toggle | setTemperature 4000 | get
    IpcHandler {
        target: "nightlight"

        function setMode(mode: string): string {
            if (!["off", "on", "auto"].includes(mode)) return `invalid mode "${mode}" (on | off | auto)`;
            root.setMode(mode);
            return "ok";
        }
        // Quick on/off (for a keybind): active → off; otherwise → on
        function toggle(): void { root.setMode(root.active ? "off" : "on"); }
        function setTemperature(kelvin: int): string {
            if (kelvin < root.minTemperature || kelvin > root.maxTemperature)
                return `temperature must be ${root.minTemperature}–${root.maxTemperature} K`;
            root.setTemperature(kelvin);
            return "ok";
        }
        function get(): string {
            return `${root.status} · ${root.settings.temperature}K · ${root.formatTime(root.settings.start)} → ${root.formatTime(root.settings.end)}`;
        }
    }
}
