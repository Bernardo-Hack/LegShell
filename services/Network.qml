pragma Singleton

import Quickshell
import Quickshell.Networking
import QtQuick

// Estado da rede (NetworkManager), via módulo Quickshell.Networking.
Singleton {
    id: root

    // Só cabo e Wi-Fi (ignora loopback, wireguard etc.)
    readonly property var devices: Networking.devices.values
        .filter(d => d.type === DeviceType.Wired || d.type === DeviceType.Wifi)

    // Prefere cabo conectado; senão, Wi-Fi conectado.
    readonly property var device: devices.find(d => d.connected && d.type === DeviceType.Wired)
        ?? devices.find(d => d.connected)
        ?? null

    readonly property bool connected: device !== null
    readonly property bool isWired: device?.type === DeviceType.Wired
    readonly property bool isWifi: device?.type === DeviceType.Wifi

    // Rede Wi-Fi conectada (pra saber nome e sinal).
    readonly property var wifiNetwork: isWifi ? device.networks.values.find(n => n.connected) ?? null : null
    readonly property string name: isWired ? (device?.name ?? "") : (wifiNetwork?.name ?? "")
    readonly property real signal: wifiNetwork?.signalStrength ?? 0

    // Internet de verdade? (Limited = conectado na rede, mas sem internet)
    readonly property bool limited: Networking.connectivity === NetworkConnectivity.Limited
        || Networking.connectivity === NetworkConnectivity.Portal

    readonly property string icon: {
        if (!connected) return Networking.wifiEnabled ? "wifi-off" : "unplug";
        if (isWired) return "ethernet-port";
        // signalStrength não testado aqui (máquina só tem cabo): aceita 0-1 ou 0-100.
        const s = signal <= 1 ? signal * 100 : signal;
        if (s >= 66) return "wifi";
        if (s >= 33) return "wifi-high";
        if (s >= 10) return "wifi-low";
        return "wifi-zero";
    }
}
