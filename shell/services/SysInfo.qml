pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// CPU, GPU, RAM usage and CPU temperature, read straight from the kernel (/proc and /sys).
Singleton {
    id: root

    property int interval: 2000 // ms between reads

    property real cpuUsage: 0   // 0.0 to 1.0
    property real memUsed: 0    // GiB
    property real memTotal: 0   // GiB
    property real cpuTemp: 0    // °C
    property real gpuUsage: 0   // 0.0 to 1.0 (render/3D engine)
    property bool hasGpu: false // false if no Intel GPU with fdinfo is found

    // Read every 2 s, on the shell's clock tick (Time: once a second already,
    // for the bar clock) instead of a timer of its own — one wakeup, not two
    Connections {
        target: Time
        function onDateChanged() {
            if (Time.date.getSeconds() % (root.interval / 1000) === 0) root.read();
        }
    }
    Component.onCompleted: read()

    function read() {
        stat.reload();
        meminfo.reload();
        if (temp.path !== "") temp.reload();
        readGpu();
    }

    // CPU: /proc/stat
    // First line: "cpu  user nice system idle iowait irq softirq steal ..."
    // They're counters that only grow, so usage is the DIFFERENCE between two reads.
    property var lastCpu: null

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const n = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = n[3] + n[4];
            const total = n.reduce((a, b) => a + b, 0);
            if (root.lastCpu) {
                const dTotal = total - root.lastCpu.total;
                const dIdle = idle - root.lastCpu.idle;
                if (dTotal > 0) root.cpuUsage = 1 - dIdle / dTotal;
            }
            root.lastCpu = { total, idle };
        }
    }

    // RAM: /proc/meminfo
    // "used" = MemTotal - MemAvailable (same calculation as htop/free)
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const kb = key => Number(text().match(new RegExp(`^${key}:\\s+(\\d+)`, "m"))?.[1] ?? 0);
            const toGiB = 1024 * 1024;
            root.memTotal = kb("MemTotal") / toGiB;
            root.memUsed = (kb("MemTotal") - kb("MemAvailable")) / toGiB;
        }
    }

    // Temperature: /sys/class/hwmon/hwmonN/temp1_input
    // The "N" can change on every boot, so a Process looks for the CPU
    // sensor (coretemp = Intel, k10temp/zenpower = AMD) once, at startup.
    Process {
        running: true
        command: ["sh", "-c", `
            for h in /sys/class/hwmon/hwmon*; do
                case "$(cat "$h/name")" in
                    coretemp|k10temp|zenpower) echo "$h/temp1_input"; exit ;;
                esac
            done`]
        stdout: StdioCollector {
            onStreamFinished: temp.path = text.trim()
        }
    }

    FileView {
        id: temp
        path: "" // filled in by the Process above
        onLoaded: root.cpuTemp = Number(text()) / 1000 // comes in thousandths of a degree
    }

    // GPU: /proc/<pid>/fdinfo/<fd>
    // Every program using the GPU has a "DRM client", and the kernel publishes how much
    // time (in nanoseconds) that client has used each GPU engine:
    //     drm-client-id:      42
    //     drm-engine-render:  2746276213200 ns
    // It's the same data nvtop/intel_gpu_top use, without needing root.
    // Usage = sum of how much each client grew ÷ elapsed time.
    // (Intel GPUs don't have a ready-made "gpu_busy_percent" like AMD ones.)
    //
    // In two steps, because reading EVERY process's fdinfo (~25 000 files) costs
    // ~160 ms of CPU — every 2 s that was most of the shell's CPU use:
    //   1. find the files of the GPU clients (open fds pointing at /dev/dri/...,
    //      one file per client): ~65 ms. When a window opens (a new program
    //      using the GPU almost always opens one), and every 10 min just in case
    //   2. every 2 s: read only those (~30 small files), here, without spawning
    //      anything
    property var gpuFiles: []
    property var lastGpu: null // { time: ms, clients: { id: ns } }

    // awk program for the search (step 1): per file, the driver and client id,
    // then "file id ns" on the render engine line (Intel drivers only)
    readonly property string gpuAwk: `
        FNR == 1 { d = ""; id = "" }
        /^drm-driver:/ { d = $2 }
        /^drm-client-id:/ { id = $2 }
        /^drm-engine-render:/ { if ((d == "i915" || d == "xe") && id != "") print FILENAME, id, $2 }`

    Process {
        id: gpuFind
        running: true
        command: ["sh", "-c", `
            find /proc/[0-9]*/fd -lname '/dev/dri/*' 2>/dev/null | sed 's#/fd/#/fdinfo/#' \
                | xargs -r awk '${root.gpuAwk}' 2>/dev/null | sort -u -k2,2 | cut -d' ' -f1`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.gpuFiles = text.split("\n").filter(f => f !== "");
                root.hasGpu = root.gpuFiles.length > 0;
            }
        }
    }
    function findGpuClients() {
        if (!gpuFind.running) gpuFind.running = true;
    }
    // A window opened: look again a moment later (once it has its GPU context)
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openwindow") rescan.restart();
        }
    }
    Timer {
        id: rescan
        interval: 2000
        onTriggered: root.findGpuClients()
    }
    Timer {
        interval: 10 * 60 * 1000
        running: true
        repeat: true
        onTriggered: root.findGpuClients()
    }

    // One FileView per client file, read synchronously on each tick. A file
    // whose program closed meanwhile just fails to load (that client drops out).
    Instantiator {
        id: gpuReaders
        model: root.gpuFiles
        delegate: FileView {
            required property string modelData
            path: modelData
            blockLoading: true
            printErrors: false
        }
    }

    function readGpu() {
        const now = Date.now();
        const clients = {};
        for (let i = 0; i < gpuReaders.count; i++) {
            const file = gpuReaders.objectAt(i);
            if (!file) continue;
            file.reload();
            const text = file.text();
            // Intel drivers only (the same rules as gpuAwk)
            const driver = text.match(/^drm-driver:\s*(\S+)/m)?.[1];
            const id = text.match(/^drm-client-id:\s*(\S+)/m)?.[1];
            const ns = text.match(/^drm-engine-render:\s*(\d+)/m)?.[1];
            if ((driver === "i915" || driver === "xe") && id && ns) clients[id] = Number(ns);
        }

        const last = root.lastGpu;
        if (last) {
            // Only compares clients that existed in both reads: an app that
            // just opened would bring all its accumulated time (false spike).
            let busyNs = 0;
            for (const id in clients)
                if (id in last.clients)
                    busyNs += Math.max(0, clients[id] - last.clients[id]);
            const elapsedNs = (now - last.time) * 1e6;
            if (elapsedNs > 0)
                root.gpuUsage = Math.min(1, busyNs / elapsedNs);
        }
        root.lastGpu = { time: now, clients };
    }
}
