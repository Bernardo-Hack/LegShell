pragma Singleton

import Quickshell
import QtQuick
import qs.config

// The countdown timer and the stopwatch of the clock panel (ClockPopup); the
// bar's clock shows them while they run (bar/widgets/Clock.qml).
// Times come from the wall clock (Date.now()), not from counting ticks, and
// survive a reload of the shell (PersistentProperties).
//
//   Timers.setDuration(300); Timers.toggleTimer()     5 min, start
//   Timers.toggleStopwatch(); Timers.lap()
// At the end, the timer sends a critical notification (it shows even with
// Do not disturb) and plays the alarm sound.
Singleton {
    id: root

    // ===== Timer =====
    // Seconds it's set to (what Zerar goes back to)
    readonly property int duration: state.duration
    readonly property bool timerRunning: state.endsAt > 0
    readonly property bool timerPaused: !timerRunning && state.pausedLeft > 0
    readonly property bool timerActive: timerRunning || timerPaused
    // Seconds left (the whole duration while it hasn't started)
    readonly property real timerLeft: timerRunning ? Math.max(0, state.endsAt - now) / 1000
        : timerPaused ? state.pausedLeft / 1000
        : state.duration
    // 1 → 0 as it runs (the ring around it)
    readonly property real timerFraction: state.duration > 0 ? timerLeft / state.duration : 0

    function setDuration(seconds: int) {
        if (timerActive) return;
        state.duration = Math.max(1, Math.min(seconds, 24 * 3600 - 1));
    }
    function addDuration(seconds: int) { setDuration(state.duration + seconds); }

    function toggleTimer() {
        if (timerRunning) {
            state.pausedLeft = Math.max(1, state.endsAt - Date.now());
            state.endsAt = 0;
        } else {
            now = Date.now();
            state.endsAt = now + (timerPaused ? state.pausedLeft : state.duration * 1000);
            state.pausedLeft = 0;
        }
    }
    function resetTimer() {
        state.endsAt = 0;
        state.pausedLeft = 0;
    }

    // ===== Stopwatch =====
    readonly property bool stopwatchRunning: state.swStart > 0
    readonly property bool stopwatchActive: stopwatchRunning || state.swAccum > 0
    // Milliseconds
    readonly property real stopwatchElapsed: state.swAccum + (stopwatchRunning ? Math.max(0, now - state.swStart) : 0)
    // Total time at each lap, in ms (first lap first)
    readonly property var laps: state.laps

    function toggleStopwatch() {
        if (stopwatchRunning) {
            state.swAccum += Date.now() - state.swStart;
            state.swStart = 0;
        } else {
            now = Date.now();
            state.swStart = now;
        }
    }
    function lap() {
        if (stopwatchRunning) state.laps = state.laps.concat([stopwatchElapsed]);
    }
    function resetStopwatch() {
        state.swStart = 0;
        state.swAccum = 0;
        state.laps = [];
    }

    // ===== Text =====
    // 75 → "01:15", 3725 → "1:02:05"
    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const pad = n => String(n).padStart(2, "0");
        const h = Math.floor(s / 3600);
        const rest = `${pad(Math.floor(s / 60) % 60)}:${pad(s % 60)}`;
        return h > 0 ? `${h}:${rest}` : rest;
    }
    // A running timer shows 4:59.2 as "05:00" (rounded up: it ends at 00:00)
    function timerText(): string { return clock(Math.ceil(timerLeft)); }
    // 12345 ms → "00:12.34" (hundredths: 2 decimals)
    function stopwatchText(ms: real): string {
        const hundredths = Math.floor(ms / 10) % 100;
        return clock(ms / 1000) + (Preferences.language === "en" ? "." : ",") + String(hundredths).padStart(2, "0");
    }

    // ===== Clock =====
    // "now", refreshed only while something runs: fast while the stopwatch is
    // on screen (hundredths), else 4 times a second
    property real now: Date.now()
    property bool fine: false   // ClockPopup sets it while showing the stopwatch
    Timer {
        running: root.timerRunning || root.stopwatchRunning
        interval: root.fine && root.stopwatchRunning ? 33 : 250
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            if (root.timerRunning && root.now >= state.endsAt) root.finish();
        }
    }

    function finish() {
        resetTimer();
        Quickshell.execDetached(["notify-send", "--app-name", I18n.t("Timer"), "--urgency", "critical",
                                 "--icon", "alarm-symbolic", I18n.t("Timer"), I18n.t("%1 terminou", clock(state.duration))]);
        Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]);
    }

    PersistentProperties {
        id: state
        reloadableId: "timers"
        property int duration: 300
        property real endsAt: 0       // ms (Date.now()) when it ends; 0 = not running
        property real pausedLeft: 0   // ms left while paused
        property real swStart: 0      // ms when the stopwatch (re)started; 0 = stopped
        property real swAccum: 0      // ms counted before that
        property var laps: []
    }
}
