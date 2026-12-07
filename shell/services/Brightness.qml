pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Brightness of EXTERNAL monitors, through DDC/CI (ddcutil): the computer talks
// to the monitor over the video cable, as if you pressed its own buttons.
// (Laptop screens use /sys/class/backlight instead — not handled here.)
//
// Needs: ddcutil + access to /dev/i2c-* (the i2c-dev module loaded and the user
// allowed — on Arch the ddcutil package's udev rule takes care of it).
//
// VCP code 0x10 = brightness, 0 to max (max is usually 100).
Singleton {
    id: root

    // [{ connector: "HDMI-A-1", bus: "8", model: "LG ULTRAGEAR", value: 50, max: 100, ready: bool }]
    property var monitors: []
    readonly property bool available: monitors.length > 0

    function find(connector: string): var {
        return monitors.find(m => m.connector === connector) ?? null;
    }

    // Replaces one monitor's object with a changed copy (a NEW array, so the
    // bindings notice: changing a field inside the old one wouldn't notify anyone).
    function update(bus: string, changes) {
        monitors = monitors.map(m => m.bus === bus ? Object.assign({}, m, changes) : m);
    }

    // ===== Detect monitors (once, at startup) =====
    Process {
        running: true
        command: ["ddcutil", "detect", "--terse"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Blocks separated by a blank line, one per display:
                //   I2C bus:  /dev/i2c-8
                //   DRM connector:  card1-HDMI-A-1
                //   Monitor:  GSM:LG ULTRAGEAR:<serial>
                root.monitors = text.split("\n\n").map(block => {
                    const bus = block.match(/I2C bus:\s+\/dev\/i2c-(\d+)/)?.[1];
                    const connector = block.match(/DRM connector:\s+card\d+-(\S+)/)?.[1];
                    const model = block.match(/Monitor:\s+[^:]*:([^:]*):/)?.[1] ?? "";
                    return bus && connector ? { connector, bus, model, value: 0, max: 100, ready: false } : null;
                }).filter(m => m);
                root.monitors.forEach(m => root.read(m.bus));
            }
        }
    }

    // ===== Read / write =====
    // One reader and one writer component, instantiated per call: each monitor
    // has its own I2C bus, so they can run at the same time.
    function read(bus: string) {
        reader.createObject(root, { bus });
    }

    Component {
        id: reader
        Process {
            id: proc
            required property string bus
            running: true
            command: ["ddcutil", "--bus", bus, "getvcp", "10", "--brief"]
            stdout: StdioCollector {
                onStreamFinished: {
                    // "VCP 10 C 50 100" → current 50, max 100
                    const m = text.match(/VCP 10 C (\d+) (\d+)/);
                    if (m) root.update(proc.bus, { value: +m[1], max: +m[2], ready: true });
                }
            }
            onExited: destroy()
        }
    }

    // Writing is slow for the monitor (~100-200ms) and a slider produces dozens of
    // values per second. So: the value shows on screen at once (update()), and
    // only the LAST value is sent, after a short pause (writeDelay).
    // pending = { bus: value } waiting to be sent.
    property var pending: ({})

    function set(connector: string, value: int) {
        const m = find(connector);
        if (!m || !m.ready) return;
        value = Math.max(0, Math.min(m.max, Math.round(value)));
        update(m.bus, { value });
        pending[m.bus] = value;
        writeDelay.restart();
    }

    // step in % of max (e.g. +10 / -10)
    function change(connector: string, step: int) {
        const m = find(connector);
        if (m) set(connector, m.value + step * m.max / 100);
    }

    // Brightness keys: every monitor ±step %, with an OSD (average of the monitors)
    function step(percent: int) {
        const ready = monitors.filter(m => m.ready);
        if (ready.length === 0) return;
        ready.forEach(m => change(m.connector, percent));
        // (re-read: change() replaced the entries with the new values)
        const now = monitors.filter(m => m.ready);
        const avg = now.reduce((sum, m) => sum + m.value / m.max, 0) / now.length;
        const icon = avg < 0.34 ? "sun-dim" : avg < 0.67 ? "sun-medium" : "sun";
        Osd.show(icon, `${Math.round(avg * 100)}%`, avg, false, I18n.t("Brilho"));
    }

    function setAll(value: int) {
        monitors.forEach(m => set(m.connector, value));
    }

    Timer {
        id: writeDelay
        interval: 250
        onTriggered: {
            for (const bus in root.pending)
                writer.createObject(root, { bus, value: root.pending[bus] });
            root.pending = {};
        }
    }

    Component {
        id: writer
        Process {
            required property string bus
            required property int value
            running: true
            // --noverify: don't read the value back to check (halves the time)
            command: ["ddcutil", "--bus", bus, "setvcp", "10", `${value}`, "--noverify"]
            onExited: destroy()
        }
    }

    // qs -c legshell ipc call brightness set 70     → every monitor at 70%
    // qs -c legshell ipc call brightness up | down   → ±10% (for keybinds)
    // qs -c legshell ipc call brightness get
    IpcHandler {
        target: "brightness"

        function set(percent: int): string {
            if (percent < 0 || percent > 100) return "brightness must be 0–100 %";
            if (!root.available) return "no DDC/CI monitor found";
            root.monitors.forEach(m => root.set(m.connector, percent * m.max / 100));
            return "ok";
        }
        function up(): void { root.step(10); }
        function down(): void { root.step(-10); }
        function get(): string {
            return root.monitors.map(m => `${m.connector}: ${Math.round(m.value * 100 / m.max)}%`).join("\n");
        }
    }
}
