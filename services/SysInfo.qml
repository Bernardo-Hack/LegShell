pragma Singleton

import Quickshell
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

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            if (temp.path !== "") temp.reload();
            if (!gpuProc.running) gpuProc.running = true;
        }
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
    property var lastGpu: null // { time: ms, clients: { id: ns } }

    Process {
        id: gpuProc
        // One "cat" + one "awk" for everything (fast: ~50ms). Every fdinfo file
        // starts with "pos:", so that's where the previous file's state is reset.
        command: ["sh", "-c", `
            cat /proc/[0-9]*/fdinfo/* 2>/dev/null | awk '
                /^pos:/ { d = ""; id = "" }
                /^drm-driver:/ { d = $2 }
                /^drm-client-id:/ { id = $2 }
                /^drm-engine-render:/ { if ((d == "i915" || d == "xe") && id != "") print id, $2 }
            ' | sort -u`]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = Date.now();
                const clients = {};
                for (const line of text.trim().split("\n")) {
                    const [id, ns] = line.split(" ");
                    if (id) clients[id] = Number(ns);
                }
                root.hasGpu = Object.keys(clients).length > 0;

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
    }
}
