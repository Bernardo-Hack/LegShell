pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Uso de CPU, GPU, RAM e temperatura da CPU, lidos direto do kernel (/proc e /sys).
Singleton {
    id: root

    property int interval: 2000 // ms entre leituras

    property real cpuUsage: 0   // 0.0 a 1.0
    property real memUsed: 0    // GiB
    property real memTotal: 0   // GiB
    property real cpuTemp: 0    // °C
    property real gpuUsage: 0   // 0.0 a 1.0 (motor de render/3D)
    property bool hasGpu: false // false se não achar GPU Intel com fdinfo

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
    // Primeira linha: "cpu  user nice system idle iowait irq softirq steal ..."
    // São contadores que só crescem, então o uso é a DIFERENÇA entre duas leituras.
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
    // "usado" = MemTotal - MemAvailable (mesmo cálculo do htop/free)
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

    // Temperatura: /sys/class/hwmon/hwmonN/temp1_input
    // O número "N" pode mudar a cada boot, então um Process procura o sensor
    // da CPU (coretemp = Intel, k10temp/zenpower = AMD) uma vez, na inicialização.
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
        path: "" // preenchido pelo Process acima
        onLoaded: root.cpuTemp = Number(text()) / 1000 // vem em milésimos de grau
    }

    // GPU: /proc/<pid>/fdinfo/<fd>
    // Cada programa que usa a GPU tem um "cliente DRM", e o kernel publica quanto
    // tempo (em nanossegundos) aquele cliente já ocupou cada motor da GPU:
    //     drm-client-id:      42
    //     drm-engine-render:  2746276213200 ns
    // É o mesmo dado que o nvtop/intel_gpu_top usam, sem precisar de root.
    // Uso = soma do quanto cada cliente cresceu ÷ tempo que passou.
    // (A GPU Intel não tem um "gpu_busy_percent" pronto como as AMD.)
    property var lastGpu: null // { time: ms, clients: { id: ns } }

    Process {
        id: gpuProc
        // Um "cat" + um "awk" pra tudo (rápido: ~50ms). Cada arquivo fdinfo
        // começa com "pos:", então é aí que zera o estado do arquivo anterior.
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
                    // Só compara clientes que existiam nas duas leituras: um app
                    // que acabou de abrir traria todo o tempo acumulado dele (pico falso).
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
