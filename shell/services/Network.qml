pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick

// Network state (NetworkManager), via the Quickshell.Networking module.
Singleton {
    id: root

    // Only wired and Wi-Fi (ignores loopback, wireguard etc.)
    readonly property var devices: Networking.devices.values
        .filter(d => d.type === DeviceType.Wired || d.type === DeviceType.Wifi)

    // Prefers a connected cable; otherwise, connected Wi-Fi.
    readonly property var device: devices.find(d => d.connected && d.type === DeviceType.Wired)
        ?? devices.find(d => d.connected)
        ?? null

    readonly property bool connected: device !== null
    readonly property bool isWired: device?.type === DeviceType.Wired
    readonly property bool isWifi: device?.type === DeviceType.Wifi

    // Connected Wi-Fi network (to know its name and signal).
    readonly property var wifiNetwork: isWifi ? device.networks.values.find(n => n.connected) ?? null : null
    readonly property string name: isWired ? (device?.name ?? "") : (wifiNetwork?.name ?? "")
    readonly property real signal: wifiNetwork?.signalStrength ?? 0

    // Real internet? (Limited = connected to the network, but no internet)
    readonly property bool limited: Networking.connectivity === NetworkConnectivity.Limited
        || Networking.connectivity === NetworkConnectivity.Portal

    readonly property string icon: {
        if (!connected) return Networking.wifiEnabled ? "wifi-off" : "unplug";
        if (isWired) return "network";
        // signalStrength not tested here (this machine is wired only): accepts 0-1 or 0-100.
        const s = signal <= 1 ? signal * 100 : signal;
        if (s >= 66) return "wifi";
        if (s >= 33) return "wifi-high";
        if (s >= 10) return "wifi-low";
        return "wifi-zero";
    }

    // ===== Speed (download / upload) =====
    // /proc/net/dev has each interface's TOTAL bytes since boot. Reading it every
    // second, the difference between two readings = bytes per second.
    // Only the active interface counts: VPN traffic (wireguard) also passes
    // through the cable, so summing everything would count it twice.
    readonly property string interfaceName: device?.name ?? ""

    property real downRate: 0   // bytes/s
    property real upRate: 0
    // Last 60 seconds, oldest first: [{ down, up }] (for the graph)
    readonly property int historyLength: 60
    property var history: []

    property var lastSample: null   // { rx, tx, time }

    FileView {
        id: netDev
        path: "/proc/net/dev"
    }

    // Once a second, on the shell's clock tick (no timer of its own)
    Connections {
        target: Time
        function onDateChanged() { root.read(); }
    }
    function read() {
        netDev.reload();
        root.sample(netDev.text());
    }

    function sample(text: string) {
        // "  enp129s0: 757584398 784933 0 ... 124463901 ..."
        //   after the ":" → field 0 = received bytes, field 8 = sent bytes
        let rx = 0, tx = 0;
        for (const line of text.split("\n").slice(2)) {
            const colon = line.indexOf(":");
            if (colon < 0) continue;
            const name = line.slice(0, colon).trim();
            if (name === "lo" || (interfaceName !== "" && name !== interfaceName)) continue;
            const fields = line.slice(colon + 1).trim().split(/\s+/);
            rx += +fields[0];
            tx += +fields[8];
        }

        const now = Date.now();
        const last = lastSample;
        lastSample = { rx, tx, time: now };
        // First reading, or the interface changed (counters jump): no rate yet.
        if (!last || rx < last.rx || tx < last.tx) return;

        const seconds = (now - last.time) / 1000;
        downRate = (rx - last.rx) / seconds;
        upRate = (tx - last.tx) / seconds;
        history = [...history, { down: downRate, up: upRate }].slice(-historyLength);
    }

    onInterfaceNameChanged: {
        lastSample = null;
        refreshIp();
    }

    // 3456 → "3.4 kB/s" (powers of 1000, like Noctalia and most system monitors)
    function formatRate(bytes: real): string {
        const units = ["B/s", "kB/s", "MB/s", "GB/s"];
        let i = 0;
        while (bytes >= 1000 && i < units.length - 1) {
            bytes /= 1000;
            i++;
        }
        return `${bytes.toFixed(i === 0 ? 0 : 1)} ${units[i]}`;
    }

    // ===== IP address =====
    // Networking doesn't expose the IP; "ip -j" (JSON) gives it.
    property string ipAddress: ""

    Process {
        id: ipReader
        command: ["ip", "-j", "-4", "addr", "show", "dev", root.interfaceName]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.ipAddress = JSON.parse(text)[0]?.addr_info?.[0]?.local ?? "";
                } catch (e) {
                    root.ipAddress = "";
                }
            }
        }
    }

    function refreshIp() {
        if (interfaceName === "") ipAddress = "";
        else ipReader.running = true;
    }

    onConnectedChanged: refreshIp()

    // ===== Saved Wi-Fi networks: connect automatically? =====
    // Quickshell.Networking only has autoconnect per DEVICE; per network it's
    // the NetworkManager connection's setting, so this asks nmcli.
    //   { "Casa_5G": { uuid: "…", on: true } }   (by SSID)
    // Read when asked (the launcher's Rede page), and again after a change.
    property var autoconnect: ({})

    function refreshAutoconnect() {
        if (!autoReader.running) autoReader.running = true;
    }
    function setAutoconnect(ssid: string, on: bool) {
        const uuid = autoconnect[ssid]?.uuid;
        if (!uuid) return;
        autoWriter.command = ["nmcli", "connection", "modify", uuid, "connection.autoconnect", on ? "yes" : "no"];
        autoWriter.running = true;
    }

    Process {
        id: autoReader
        // One line per saved Wi-Fi connection: uuid:yes|no:SSID
        command: ["sh", "-c", "for u in $(nmcli -g UUID,TYPE connection show | grep ':802-11-wireless$' | cut -d: -f1); do "
            + "printf '%s:%s\\n' \"$u\" \"$(nmcli -g connection.autoconnect,802-11-wireless.ssid connection show \"$u\" | tr '\\n' ':' | sed 's/:$//')\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const line of text.split("\n").filter(l => l)) {
                    const [uuid, on, ...ssid] = line.split(":");
                    map[ssid.join(":")] = { uuid, on: on === "yes" };
                }
                root.autoconnect = map;
            }
        }
    }
    Process {
        id: autoWriter
        onExited: root.refreshAutoconnect()
    }
    Component.onCompleted: {
        read();
        refreshIp();
    }
}
