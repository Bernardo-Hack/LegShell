import Quickshell
import Quickshell.Bluetooth
// "as Net": the module has a type called Network, which would hide our
// services' Network singleton (Network.downRate etc.)
import Quickshell.Networking as Net
import QtQuick
import qs.launcher
import qs.services

// "Settings" section: hardware quick settings, like Noctalia's control center.
//
// Left (the list) = the categories: Áudio, Brilho, Rede, Bluetooth.
// Right (the preview) = the selected category's PAGE, with all its controls.
//
// Each page is a list of "rows" (see rows() below). With the keyboard:
//   ↑/↓        pick the category
//   ⇧↑/⇧↓      pick a control inside the page (focusRow)
//   ⇧←/⇧→      adjust it (sliders)
//   ⏎ / ⇧⏎     use it (e.g. make this the default output / mute it)
//   ⇧⌦         forget (Wi-Fi network, Bluetooth device)
// Everything also works with the mouse in the page.
//
// Enter here keeps the launcher open (activate() returns true), so you can
// change several things in a row.
Provider {
    id: root

    key: "settings"
    name: "Configurações"
    icon: "sliders-horizontal"
    maxInAll: 3
    allNeedsQuery: true   // on the empty "All" it would only be noise
    hint: "⇧↑↓ control   ⇧←→ adjust   ⏎ use"
    preview: Component { SettingsPreview {} }

    // ===== Categories (the left list) =====
    // "words" = extra search terms (e.g. "som" finds Áudio). Device names are
    // added too, so typing "echo" or "fone" also finds the right category.
    function search(text: string): var {
        const query = normalize(text.trim());
        const categories = [
            {
                key: "settings:audio",
                kind: "audio",
                title: "Áudio",
                subtitle: Audio.sink
                    ? `${Audio.sinkName} · ${Audio.muted ? "mudo" : Audio.percent + "%"}`
                    : "Nenhum dispositivo",
                icon: Audio.muted ? "volume-x" : "volume-2",
                words: "som volume microfone mic saida entrada alto falante "
                    + [...Audio.sinks, ...Audio.sources].map(n => Audio.nodeName(n)).join(" ")
            },
            {
                key: "settings:display",
                kind: "display",
                title: "Brilho",
                subtitle: Brightness.available
                    ? Brightness.monitors.map(m => `${m.connector} ${m.ready ? Math.round(m.value * 100 / m.max) + "%" : "…"}`).join(" · ")
                    : "Nenhum monitor com DDC/CI",
                icon: "sun",
                words: "monitor tela luz ddc night light luz noturna"
            },
            {
                key: "settings:network",
                kind: "network",
                title: "Rede",
                subtitle: !Network.connected ? "Desconectado"
                    : `${Network.isWired ? "Cabo" : Network.name} · ↓ ${Network.formatRate(Network.downRate)}  ↑ ${Network.formatRate(Network.upRate)}`,
                icon: Network.icon,
                words: "internet wifi cabo ethernet download upload velocidade ip"
            },
            {
                key: "settings:bluetooth",
                kind: "bluetooth",
                title: "Bluetooth",
                subtitle: !adapter ? "Nenhum adaptador"
                    : !adapter.enabled ? "Desligado"
                    : connectedCount > 0 ? `Ligado · ${connectedCount} conectado${connectedCount > 1 ? "s" : ""}`
                    : "Ligado",
                icon: !adapter || !adapter.enabled ? "bluetooth-off" : "bluetooth",
                words: "fone headset dispositivo parear"
            }
        ];

        return categories
            .filter(c => !query || normalize([c.title, c.subtitle, c.words].join(" ")).includes(query))
            .map(c => Object.assign(c, { provider: root }));   // the page needs to reach rows()
    }

    // ===== Pages: rows per category =====
    // Row types (the preview draws each one):
    //   label      a small title inside the page        (not focusable)
    //   meters     download/upload + graph + details    (not focusable)
    //   note       a line of explanation                (not focusable)
    //   audio      an audio device: slider + mute + "in use"
    //   brightness a monitor: slider
    //   action     icon + title + subtitle; ⏎ does something (connect, toggle...)
    //
    // Rows only carry STRUCTURE (which devices exist, which is the default...);
    // live values (volume, speed) are read straight by the preview. That way the
    // list doesn't change every second, and a slider being dragged isn't recreated.
    function rows(kind: string): var {
        switch (kind) {
        case "audio": return audioRows();
        case "display": return displayRows();
        case "network": return networkRows();
        case "bluetooth": return bluetoothRows();
        }
        return [];
    }

    function focusable(row): bool {
        return ["audio", "brightness", "action", "temperature", "time"].includes(row.type);
    }

    // --- Audio: every output and input, the default one marked ---
    function audioRows(): var {
        const list = [{ key: "label:out", type: "label", title: "Saída" }];
        for (const node of Audio.sinks) list.push({
            key: "sink:" + node.id, type: "audio", kind: "sink", node, isDefault: node === Audio.sink
        });
        list.push({ key: "label:in", type: "label", title: "Entrada" });
        for (const node of Audio.sources) list.push({
            key: "source:" + node.id, type: "audio", kind: "source", node, isDefault: node === Audio.source
        });
        return list;
    }

    // --- Display: brightness of each monitor + night light ---
    function displayRows(): var {
        const list = [{ key: "label:brightness", type: "label", title: "Brilho" }];
        if (!Brightness.available) list.push({
            key: "note:noddc", type: "note",
            title: "Nenhum monitor respondeu ao DDC/CI. Ele precisa estar ligado no menu do monitor, e o ddcutil instalado."
        });
        for (const m of Brightness.monitors) list.push({
            key: "brightness:" + m.connector, type: "brightness", connector: m.connector, model: m.model
        });
        return list.concat(nightLightRows());
    }

    // Night light (services/NightLight.qml, through hyprsunset)
    function nightLightRows(): var {
        const list = [{ key: "label:night", type: "label", title: "Luz noturna" }];
        if (!NightLight.installed) return list.concat([{
            key: "note:nohyprsunset", type: "note",
            title: "Precisa do hyprsunset: sudo pacman -S hyprsunset"
        }]);

        list.push({
            key: "night:mode", type: "action", kind: "nightMode",
            icon: NightLight.active ? "moon-star" : "moon",
            title: "Luz noturna",
            subtitle: NightLight.status,
            hint: "⏎ next mode"
        });
        list.push({ key: "night:temperature", type: "temperature" });
        // The schedule only matters in the automatic mode
        if (NightLight.settings.mode === "auto") {
            list.push({ key: "night:start", type: "time", which: "start", icon: "sunset", title: "Começa às" });
            list.push({ key: "night:end", type: "time", which: "end", icon: "sunrise", title: "Termina às" });
        }
        return list;
    }

    // --- Network: meters on top, then the connections ---
    function networkRows(): var {
        const list = [{ key: "meters", type: "meters" }];

        const wired = Network.devices.filter(d => d.type === Net.DeviceType.Wired);
        const wifi = Network.devices.filter(d => d.type === Net.DeviceType.Wifi);

        list.push({ key: "label:conn", type: "label", title: "Conexões" });
        for (const dev of wired) list.push({
            key: "wired:" + dev.name, type: "action", kind: "wired", device: dev,
            icon: dev.connected ? "ethernet-port" : "unplug",
            title: `Cabo · ${dev.name}`,
            subtitle: dev.connected ? "Conectado" : "Desconectado",
            hint: "⏎ open nmtui"
        });

        // Wi-Fi: only if there's a Wi-Fi card (this desktop has none).
        if (wifi.length === 0) return list;

        const on = Net.Networking.wifiEnabled;
        list.push({
            key: "wifi:toggle", type: "action", kind: "wifiToggle",
            icon: on ? "wifi" : "wifi-off",
            title: "Wi-Fi",
            subtitle: !Net.Networking.wifiHardwareEnabled ? "Bloqueado (botão/rfkill)" : on ? "Ligado" : "Desligado",
            hint: on ? "⏎ turn off" : "⏎ turn on"
        });
        if (!on) return list;

        const networks = [];
        for (const dev of wifi)
            for (const net of dev.networks.values)
                if (net.name) networks.push(net);
        // Connected first, then saved, then strongest signal
        networks.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));

        if (networks.length > 0) list.push({ key: "label:wifi", type: "label", title: "Redes Wi-Fi" });
        for (const net of networks) {
            const open = net.security === Net.WifiSecurityType.Open;
            const signal = Math.round(net.signalStrength <= 1 ? net.signalStrength * 100 : net.signalStrength);
            list.push({
                key: "wifi:" + net.name, type: "action", kind: "wifi", network: net,
                icon: net.connected ? "circle-check" : open ? "wifi" : "lock",
                title: net.name,
                subtitle: [net.connected ? "Conectado" : net.known ? "Salva" : open ? "Aberta" : "Protegida", signal + "%"].join(" · "),
                hint: net.connected ? "⏎ disconnect   ⇧⌦ forget" : net.known ? "⏎ connect   ⇧⌦ forget" : "⏎ connect"
            });
        }
        return list;
    }

    // --- Bluetooth: adapter, search, devices ---
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property int connectedCount: adapter?.devices.values.filter(d => d.connected).length ?? 0

    function bluetoothRows(): var {
        if (!adapter) return [{
            key: "note:nobt", type: "note",
            title: "Nenhum adaptador Bluetooth encontrado. Se o computador tiver um, o serviço precisa estar ativo: systemctl enable --now bluetooth"
        }];

        const on = adapter.enabled;
        const list = [{
            key: "bt:toggle", type: "action", kind: "btToggle",
            icon: on ? "bluetooth" : "bluetooth-off",
            title: "Bluetooth",
            subtitle: adapter.state === BluetoothAdapterState.Blocked ? "Bloqueado (rfkill)" : on ? "Ligado" : "Desligado",
            hint: on ? "⏎ turn off" : "⏎ turn on"
        }];
        if (!on) return list;

        list.push({
            key: "bt:scan", type: "action", kind: "btScan",
            icon: "bluetooth-searching",
            title: adapter.discovering ? "Procurando…" : "Procurar dispositivos",
            subtitle: adapter.discovering ? "Dispositivos novos aparecem abaixo" : "Para parear um dispositivo novo",
            hint: adapter.discovering ? "⏎ stop" : "⏎ search"
        });

        // Paired ones always; new ones only while searching (with a name: nameless ones are noise).
        const devices = adapter.devices.values
            .filter(d => d.paired || (adapter.discovering && d.deviceName))
            .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name));

        if (devices.length > 0) list.push({ key: "label:devices", type: "label", title: "Dispositivos" });
        for (const dev of devices) {
            const busy = dev.pairing || dev.state === BluetoothDeviceState.Connecting
                || dev.state === BluetoothDeviceState.Disconnecting;
            list.push({
                key: "bt:" + dev.address, type: "action", kind: "bt", device: dev,
                icon: dev.connected ? "bluetooth-connected" : "bluetooth",
                title: dev.name || dev.address,
                subtitle: [
                    dev.pairing ? "Pareando…"
                        : dev.state === BluetoothDeviceState.Connecting ? "Conectando…"
                        : dev.state === BluetoothDeviceState.Disconnecting ? "Desconectando…"
                        : dev.connected ? "Conectado" : dev.paired ? "Pareado" : "Novo",
                    dev.batteryAvailable ? `bateria ${Math.round(dev.battery * 100)}%` : ""
                ].filter(t => t).join(" · "),
                hint: busy ? "" : dev.connected ? "⏎ disconnect   ⇧⌦ forget"
                    : dev.paired ? "⏎ connect   ⇧⌦ forget" : "⏎ pair"
            });
        }
        return list;
    }

    // ===== Focus inside the page =====
    // Index (in rows()) of the control that ⇧←→ / ⏎ act on. -1 = none.
    property int focusRow: -1

    // Called by the page when the category changes: focus its first control.
    function resetFocus(kind: string) {
        focusRow = rows(kind).findIndex(r => focusable(r));
    }

    // ⇧↑/⇧↓
    function navigate(item, step: int) {
        const list = rows(item.kind);
        const n = list.length;
        let i = focusRow;
        for (let tries = 0; tries < n; tries++) {
            i = (i + step + n) % n;
            if (focusable(list[i])) {
                focusRow = i;
                return;
            }
        }
    }

    function focusedRow(item): var {
        return rows(item.kind)[focusRow] ?? null;
    }

    // ===== Actions on a row (keyboard and mouse use the same ones) =====
    function useRow(row, alt: bool): bool {
        if (!row) return true;
        switch (row.kind) {
        case "sink":
        case "source":
            // ⏎ = make it the default   ⇧⏎ = mute/unmute it
            if (alt) toggleMute(row.node);
            else if (row.kind === "sink") Audio.setDefaultSink(row.node);
            else Audio.setDefaultSource(row.node);
            return true;
        case "wired":
            Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui"]);
            return false;   // closes the launcher (the terminal opens)
        case "wifiToggle":
            Net.Networking.wifiEnabled = !Net.Networking.wifiEnabled;
            return true;
        case "wifi": {
            const net = row.network;
            if (net.connected) net.disconnect();
            else if (net.known || net.security === Net.WifiSecurityType.Open) net.connect();
            else {
                // New protected network: the password is typed in nmtui
                Quickshell.execDetached(["uwsm", "app", "--", "kitty", "-e", "nmtui-connect", net.name]);
                return false;
            }
            return true;
        }
        case "nightMode":
            NightLight.cycleMode();
            return true;
        case "btToggle":
            adapter.enabled = !adapter.enabled;
            return true;
        case "btScan":
            adapter.discovering = !adapter.discovering;
            return true;
        case "bt": {
            const dev = row.device;
            if (dev.pairing || dev.state === BluetoothDeviceState.Connecting) return true;
            if (dev.connected) dev.disconnect();
            else if (dev.paired) dev.connect();
            else {
                // Trusted = reconnects by itself next time, without asking
                dev.trusted = true;
                dev.pair();
            }
            return true;
        }
        }
        return true;
    }

    function adjustRow(row, step: int) {
        if (!row) return;
        if (row.type === "audio") setNodeVolume(row.node, (row.node.audio?.volume ?? 0) + step * 0.05);
        else if (row.type === "brightness") Brightness.change(row.connector, step * 10);
        else if (row.type === "temperature") NightLight.changeTemperature(step);
        else if (row.type === "time") NightLight.changeTime(row.which, step);
    }

    function forgetRow(row): bool {
        if (row?.kind === "wifi" && row.network.known) {
            row.network.forget();
            return true;
        }
        if (row?.kind === "bt" && row.device.paired) {
            row.device.forget();
            return true;
        }
        return false;
    }

    function setNodeVolume(node, value: real) {
        const audio = node?.audio;
        if (!audio) return;
        audio.muted = false;
        audio.volume = Math.round(Math.max(0, Math.min(1, value)) * 100) / 100;
    }

    function toggleMute(node) {
        if (node?.audio) node.audio.muted = !node.audio.muted;
    }

    // ===== Launcher hooks (act on the focused control) =====
    function activate(item, alt: bool) { return useRow(focusedRow(item), alt); }
    function adjust(item, step: int) { adjustRow(focusedRow(item), step); }
    function remove(item): bool { return forgetRow(focusedRow(item)); }

    // Search for Bluetooth devices / Wi-Fi networks only while the launcher is
    // open (it keeps the radio busy and drains battery on a laptop).
    Connections {
        target: Launcher
        function onOpenChanged() {
            if (Launcher.open) NightLight.detect();
            if (!Launcher.open && root.adapter?.discovering) root.adapter.discovering = false;
            for (const dev of Network.devices.filter(d => d.type === Net.DeviceType.Wifi))
                dev.scannerEnabled = Launcher.open;
        }
    }

    // Singletons are only created when first used. Using Brightness here (the
    // provider is created at startup) makes it detect the monitors right away
    // and registers its IPC (qs ipc call brightness ...) before the launcher opens.
    readonly property bool brightnessAvailable: Brightness.available
    // Same for NightLight: its automatic mode must run from startup, not only
    // after the launcher is opened.
    readonly property bool nightLightActive: NightLight.active
}
