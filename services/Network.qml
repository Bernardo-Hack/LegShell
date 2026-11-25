pragma Singleton

import Quickshell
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
        if (isWired) return "ethernet-port";
        // signalStrength not tested here (this machine is wired only): accepts 0-1 or 0-100.
        const s = signal <= 1 ? signal * 100 : signal;
        if (s >= 66) return "wifi";
        if (s >= 33) return "wifi-high";
        if (s >= 10) return "wifi-low";
        return "wifi-zero";
    }
}
