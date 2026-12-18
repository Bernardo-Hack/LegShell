pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config

// Screen brightness, from two sources:
//
// - EXTERNAL monitors, through DDC/CI (ddcutil): the computer talks to the
//   monitor over the video cable, as if you pressed its own buttons. Needs
//   ddcutil + access to /dev/i2c-* (on Arch the ddcutil package's udev rule
//   takes care of it). VCP code 0x10 = brightness, 0 to max (usually 100).
// - A LAPTOP's own screen, through the kernel's backlight
//   (/sys/class/backlight/<device>). Reading is a plain file; writing goes
//   through logind (SetBrightness), which lets the user of the active session
//   change it without root or a udev rule.
//
// Both end up in the same list, so the page, the keys and the IPC treat them
// alike.
Singleton {
    id: root

    // [{ connector: "HDMI-A-1", kind: "ddc" | "backlight", bus: "8" (ddc),
    //    device: "intel_backlight" (backlight), model: "LG ULTRAGEAR",
    //    value: 50, max: 100,
    //    ready: read at least once, failed: gave up reading it, reading: a read is under way }]
    property var monitors: []
    readonly property bool available: monitors.length > 0

    function find(connector: string): var {
        return monitors.find(m => m.connector === connector) ?? null;
    }

    // Replaces one monitor's object with a changed copy (a NEW array, so the
    // bindings notice: changing a field inside the old one wouldn't notify anyone).
    function update(connector: string, changes) {
        monitors = monitors.map(m => m.connector === connector ? Object.assign({}, m, changes) : m);
    }

    // Adds what one source found. The laptop screen wins over a DDC entry for
    // the same output: a laptop panel doesn't answer DDC/CI anyway.
    function add(found: var) {
        const backlit = found.filter(m => m.kind === "backlight").map(m => m.connector);
        const kept = monitors.filter(m => !backlit.includes(m.connector));
        const taken = kept.map(m => m.connector);
        const fresh = found.filter(m => !taken.includes(m.connector));
        monitors = [...fresh.filter(m => m.kind === "backlight"), ...kept, ...fresh.filter(m => m.kind !== "backlight")];
        fresh.forEach(m => read(m.connector));
    }

    function entry(fields): var {
        return Object.assign({ bus: "", device: "", model: "", value: 0, max: 100, ready: false, failed: false, reading: false }, fields);
    }

    // ===== Detect (once, at startup) =====
    Process {
        running: true
        command: ["ddcutil", "detect", "--terse"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Blocks separated by a blank line, one per display:
                //   Display 1
                //      I2C bus:  /dev/i2c-8
                //      DRM connector:  card1-HDMI-A-1
                //      Monitor:  GSM:LG ULTRAGEAR:<serial>
                // Only "Display N" blocks: ddcutil also lists outputs that
                // don't answer DDC/CI as "Invalid display" (a laptop's own
                // screen, a monitor with DDC/CI off) or "Phantom display" (a
                // second connector for the same monitor). Reading those never
                // works, and they'd be stuck on "reading" forever.
                root.add(text.split("\n\n").filter(block => /^Display\b/.test(block.trim())).map(block => {
                    const bus = block.match(/I2C bus:\s+\/dev\/i2c-(\d+)/)?.[1];
                    const connector = block.match(/DRM connector:\s+card\d+-(\S+)/)?.[1];
                    const model = block.match(/Monitor:\s+[^:]*:([^:]*):/)?.[1] ?? "";
                    return bus && connector ? root.entry({ connector, kind: "ddc", bus, model }) : null;
                }).filter(m => m));
            }
        }
    }

    Process {
        running: true
        // One line per backlight device ("intel_backlight raw 96000") and one
        // per connected built-in panel ("panel card1-eDP-1": eDP, LVDS, DSI),
        // to give the device the output's name.
        command: ["sh", "-c", `
            for d in /sys/class/backlight/*; do
                [ -r "$d/max_brightness" ] || continue
                echo "\${d##*/} $(cat "$d/type" 2>/dev/null || echo raw) $(cat "$d/max_brightness")"
            done
            for c in /sys/class/drm/card*-eDP-* /sys/class/drm/card*-LVDS-* /sys/class/drm/card*-DSI-*; do
                [ "$(cat "$c/status" 2>/dev/null)" = connected ] && echo "panel \${c##*/}"
            done
            true`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").map(l => l.split(" ")).filter(l => l.length === 3 || l[0] === "panel");
                const panel = lines.find(l => l[0] === "panel")?.[1]?.replace(/^card\d+-/, "");
                // A laptop can have more than one device for the same screen
                // (the firmware's acpi_video0 and the GPU's intel_backlight).
                // Same order as the desktops use: firmware, platform, then raw.
                const rank = type => ["firmware", "platform", "raw"].indexOf(type);
                const device = lines.filter(l => l[0] !== "panel" && +l[2] > 0)
                                    .sort((a, b) => rank(a[1]) - rank(b[1]))[0];
                if (device)
                    root.add([root.entry({ connector: panel ?? device[0], kind: "backlight", device: device[0], max: +device[2] })]);
            }
        }
    }

    // ===== Read =====
    // One reader per call: each monitor has its own I2C bus, so they can run at
    // the same time. DDC/CI sometimes doesn't answer a single read (right after
    // login, with the monitor still waking up), so a failed read is tried again
    // after retryDelays (ms); after the last one the monitor shows as "didn't
    // answer" until refresh() tries again.
    readonly property var retryDelays: [2000, 5000, 10000]

    function read(connector: string) {
        const m = find(connector);
        if (!m || m.reading) return;
        update(connector, { reading: true, failed: false });
        startRead(connector, 0);
    }

    function startRead(connector: string, attempt: int) {
        const m = find(connector);
        if (!m) return;
        const command = m.kind === "backlight"
            ? ["cat", `/sys/class/backlight/${m.device}/brightness`]
            : ["ddcutil", "--bus", m.bus, "getvcp", "10", "--brief"];
        reader.createObject(root, { connector, attempt, command });
    }

    // Reads again what may have changed or failed: called when the brightness
    // page opens (the monitor's own buttons and the laptop's firmware keys
    // change it behind our back).
    function refresh() {
        monitors.forEach(m => read(m.connector));
    }

    function readDone(connector: string, attempt: int, value: int, max: int) {
        if (value >= 0) {
            // A value waiting to be written is newer than what was read.
            const changes = { ready: true, failed: false, reading: false, max };
            if (!(connector in pending)) changes.value = value;
            update(connector, changes);
        } else if (attempt < retryDelays.length) {
            retry.createObject(root, { connector, attempt: attempt + 1, interval: retryDelays[attempt] });
        } else {
            update(connector, { failed: true, reading: false });
        }
    }

    Component {
        id: reader
        Process {
            id: proc
            required property string connector
            required property int attempt
            running: true
            stdout: StdioCollector {
                onStreamFinished: {
                    const m = root.find(proc.connector);
                    if (!m) return;
                    if (m.kind === "backlight") {
                        // the file holds just the number
                        const value = parseInt(text);
                        root.readDone(proc.connector, proc.attempt, isNaN(value) ? -1 : value, m.max);
                    } else {
                        // "VCP 10 C 50 100" → current 50, max 100
                        const vcp = text.match(/VCP 10 C (\d+) (\d+)/);
                        root.readDone(proc.connector, proc.attempt, vcp ? +vcp[1] : -1, vcp ? +vcp[2] : m.max);
                    }
                }
            }
            onExited: destroy()
        }
    }

    Component {
        id: retry
        Timer {
            required property string connector
            required property int attempt
            running: true
            onTriggered: {
                root.startRead(connector, attempt);
                destroy();
            }
        }
    }

    // ===== Write =====
    // Writing is slow for a DDC monitor (~100-200ms) and a slider produces
    // dozens of values per second. So: the value shows on screen at once
    // (update()), and only the LAST value is sent, after a short pause
    // (writeDelay). pending = { connector: value } waiting to be sent.
    property var pending: ({})

    function set(connector: string, value: int) {
        const m = find(connector);
        if (!m || !m.ready) return;
        // A backlight at 0 is often fully off (a black screen, hard to find the
        // way back from): the laptop screen stops at 1%.
        const min = m.kind === "backlight" ? Math.ceil(m.max / 100) : 0;
        value = Math.max(min, Math.min(m.max, Math.round(value)));
        update(connector, { value });
        pending[connector] = value;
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

    Timer {
        id: writeDelay
        interval: 250
        onTriggered: {
            for (const connector in root.pending) {
                const m = root.find(connector);
                if (!m) continue;
                const value = root.pending[connector];
                writer.createObject(root, { command: m.kind === "backlight"
                    // the "auto" session: ours, or the user's graphical one
                    // when the shell runs outside it (as a systemd service)
                    ? ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
                       "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", m.device, `${value}`]
                    // --noverify: don't read the value back to check (halves the time)
                    : ["ddcutil", "--bus", m.bus, "setvcp", "10", `${value}`, "--noverify"] });
            }
            root.pending = {};
        }
    }

    Component {
        id: writer
        Process {
            running: true
            stderr: StdioCollector {
                onStreamFinished: if (text.trim()) console.warn("Brightness:", text.trim())
            }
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
            if (!root.available) return "no monitor with adjustable brightness found";
            root.monitors.forEach(m => root.set(m.connector, percent * m.max / 100));
            return "ok";
        }
        function up(): void { root.step(10); }
        function down(): void { root.step(-10); }
        function get(): string {
            return root.monitors.map(m => `${m.connector}: ${m.ready ? Math.round(m.value * 100 / m.max) + "%"
                                                           : m.failed ? "didn't answer" : "reading…"}`).join("\n");
        }
    }
}
