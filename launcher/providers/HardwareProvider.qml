import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
// "as Net": the module has a type called Network, which would hide our
// services' Network singleton (Network.downRate etc.)
import Quickshell.Networking as Net
import QtQuick
import qs.launcher
import qs.services
import qs.config

// "Hardware" section: hardware quick settings, like Noctalia's control center.
//
// Left (the list) = the categories: Áudio, Brilho, Rede, Bluetooth.
// Right (the preview) = the selected category's PAGE, with all its controls.
// The page/focus/keys machinery is in launcher/PagedProvider.qml.
//
// Enter here keeps the launcher open (useRow() returns true), so you can
// change several things in a row.
PagedProvider {
    id: root

    key: "hardware"
    name: I18n.t("Hardware")
    icon: "cpu"
    shortcut: "Super+X"
    maxInAll: 3
    allNeedsQuery: true   // on the empty "All" it would only be noise

    // ===== Categories (the left list) =====
    // "words" = extra search terms (e.g. "som" finds Áudio). Device names are
    // added too, so typing "echo" or "fone" also finds the right category.
    function search(text: string): var {
        const query = normalize(text.trim());
        const categories = [
            {
                key: "settings:audio",
                kind: "audio",
                title: I18n.t("Áudio"),
                subtitle: Audio.sink
                    ? `${Audio.sinkName} · ${Audio.muted ? I18n.t("mudo") : Audio.percent + "%"}`
                    : I18n.t("Nenhum dispositivo"),
                icon: Audio.muted ? "volume-x" : "volume-2",
                words: "som volume microfone mic saida entrada alto falante "
                    + [...Audio.sinks, ...Audio.sources].map(n => Audio.nodeName(n)).join(" ")
            },
            {
                key: "settings:display",
                kind: "display",
                title: I18n.t("Brilho"),
                subtitle: Brightness.available
                    ? Brightness.monitors.map(m => `${m.connector} ${m.ready ? Math.round(m.value * 100 / m.max) + "%" : "…"}`).join(" · ")
                    : I18n.t("Nenhum monitor com DDC/CI"),
                icon: "sun",
                words: "monitor tela luz ddc night light luz noturna"
            },
            {
                key: "settings:network",
                kind: "network",
                title: I18n.t("Rede"),
                subtitle: !Network.connected ? I18n.t("Desconectado")
                    : `${Network.isWired ? I18n.t("Cabo") : Network.name} · ↓ ${Network.formatRate(Network.downRate)}  ↑ ${Network.formatRate(Network.upRate)}`,
                icon: Network.icon,
                words: "internet wifi cabo ethernet download upload velocidade ip"
            },
            {
                key: "settings:bluetooth",
                kind: "bluetooth",
                title: I18n.t("Bluetooth"),
                subtitle: !adapter ? I18n.t("Nenhum adaptador")
                    : !adapter.enabled ? I18n.t("Desligado")
                    : connectedCount > 0 ? I18n.t(connectedCount > 1 ? "Ligado · %1 conectados" : "Ligado · %1 conectado", connectedCount)
                    : I18n.t("Ligado"),
                icon: !adapter || !adapter.enabled ? "bluetooth-off" : "bluetooth",
                words: "fone headset dispositivo parear"
            },
            {
                key: "settings:power",
                kind: "power",
                title: I18n.t("Energia"),
                subtitle: [profileLabel(Power.profile),
                           Power.hasBattery ? Math.round(Power.battery.percentage * 100) + "%" : ""].filter(t => t).join(" · "),
                icon: profileIcon(Power.profile),
                words: "perfil desempenho economia equilibrado bateria inatividade bloquear suspender tela manter acordado power profile performance battery idle lock suspend screen keep awake caffeine"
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
        case "power": return powerRows();
        }
        return [];
    }

    // --- Audio: every output and input, the default one marked ---
    function audioRows(): var {
        const list = [{ key: "label:out", type: "label", title: I18n.t("Saída") }];
        for (const node of Audio.sinks) list.push({
            key: "sink:" + node.id, type: "audio", kind: "sink", node, isDefault: node === Audio.sink
        });
        // Each app's own volume (only while it's playing)
        if (Audio.apps.length > 0) {
            list.push({ key: "label:apps", type: "label", title: I18n.t("Apps") });
            for (const node of Audio.apps) list.push({ key: "app:" + node.id, type: "audio", kind: "app", node });
        }
        list.push({ key: "label:in", type: "label", title: I18n.t("Entrada") });
        for (const node of Audio.sources) list.push({
            key: "source:" + node.id, type: "audio", kind: "source", node, isDefault: node === Audio.source
        });
        return list;
    }

    // --- Display: brightness of each monitor + night light ---
    function displayRows(): var {
        const list = [{ key: "label:brightness", type: "label", title: I18n.t("Brilho") }];
        if (!Brightness.available) list.push({
            key: "note:noddc", type: "note",
            title: I18n.t("Nenhum monitor respondeu ao DDC/CI. Ele precisa estar ligado no menu do monitor, e o ddcutil instalado.")
        });
        for (const m of Brightness.monitors) list.push({
            key: "brightness:" + m.connector, type: "brightness", connector: m.connector, model: m.model
        });
        return list.concat(nightLightRows());
    }

    // Night light (services/NightLight.qml, through hyprsunset)
    function nightLightRows(): var {
        const list = [{ key: "label:night", type: "label", title: I18n.t("Luz noturna") }];
        if (!NightLight.installed) return list.concat([{
            key: "note:nohyprsunset", type: "note",
            title: I18n.t("Precisa do hyprsunset: sudo pacman -S hyprsunset")
        }]);

        list.push({
            key: "night:mode", type: "action", kind: "nightMode",
            icon: NightLight.active ? "moon-star" : "moon",
            title: I18n.t("Luz noturna"),
            subtitle: NightLight.status,
            hint: I18n.t("⏎ próximo modo")
        });
        list.push({ key: "night:temperature", type: "temperature" });
        // The schedule only matters in the automatic mode
        if (NightLight.settings.mode === "auto") {
            list.push({ key: "night:start", type: "time", which: "start", icon: "sunset", title: I18n.t("Começa às") });
            list.push({ key: "night:end", type: "time", which: "end", icon: "sunrise", title: I18n.t("Termina às") });
        }
        return list;
    }

    // --- Network: meters on top, then the connections ---
    function networkRows(): var {
        const list = [{ key: "meters", type: "meters" }];

        const wired = Network.devices.filter(d => d.type === Net.DeviceType.Wired);
        const wifi = Network.devices.filter(d => d.type === Net.DeviceType.Wifi);

        list.push({ key: "label:conn", type: "label", title: I18n.t("Conexões") });
        for (const dev of wired) list.push({
            key: "wired:" + dev.name, type: "action", kind: "wired", device: dev,
            icon: dev.connected ? "ethernet-port" : "unplug",
            title: I18n.t("Cabo · %1", dev.name),
            subtitle: dev.connected ? I18n.t("Conectado") : I18n.t("Desconectado"),
            hint: I18n.t("⏎ abrir nmtui")
        });

        // Wi-Fi: only if there's a Wi-Fi card (this desktop has none).
        if (wifi.length === 0) return list;

        const on = Net.Networking.wifiEnabled;
        list.push({
            key: "wifi:toggle", type: "action", kind: "wifiToggle",
            icon: on ? "wifi" : "wifi-off",
            title: I18n.t("Wi-Fi"),
            subtitle: !Net.Networking.wifiHardwareEnabled ? I18n.t("Bloqueado (botão/rfkill)") : on ? I18n.t("Ligado") : I18n.t("Desligado"),
            hint: on ? I18n.t("⏎ desligar") : I18n.t("⏎ ligar")
        });
        if (!on) return list;

        const networks = [];
        for (const dev of wifi)
            for (const net of dev.networks.values)
                if (net.name) networks.push(net);
        // Connected first, then saved, then strongest signal
        networks.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));

        if (networks.length > 0) list.push({ key: "label:wifi", type: "label", title: I18n.t("Redes Wi-Fi") });
        for (const net of networks) {
            const open = net.security === Net.WifiSecurityType.Open;
            const signal = Math.round(net.signalStrength <= 1 ? net.signalStrength * 100 : net.signalStrength);
            list.push({
                key: "wifi:" + net.name, type: "action", kind: "wifi", network: net,
                icon: net.connected ? "circle-check" : open ? "wifi" : "lock",
                title: net.name,
                subtitle: [net.connected ? I18n.t("Conectado") : net.known ? I18n.t("Salva") : open ? I18n.t("Aberta") : I18n.t("Protegida"), signal + "%"].join(" · "),
                hint: net.connected ? I18n.t("⏎ desconectar   ⌦ esquecer") : net.known ? I18n.t("⏎ conectar   ⌦ esquecer") : I18n.t("⏎ conectar")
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
            title: I18n.t("Nenhum adaptador Bluetooth encontrado. Se o computador tiver um, o serviço precisa estar ativo: systemctl enable --now bluetooth")
        }];

        const on = adapter.enabled;
        const list = [{
            key: "bt:toggle", type: "action", kind: "btToggle",
            icon: on ? "bluetooth" : "bluetooth-off",
            title: I18n.t("Bluetooth"),
            subtitle: adapter.state === BluetoothAdapterState.Blocked ? I18n.t("Bloqueado (rfkill)") : on ? I18n.t("Ligado") : I18n.t("Desligado"),
            hint: on ? I18n.t("⏎ desligar") : I18n.t("⏎ ligar")
        }];
        if (!on) return list;

        list.push({
            key: "bt:scan", type: "action", kind: "btScan",
            icon: "bluetooth-searching",
            title: adapter.discovering ? I18n.t("Procurando…") : I18n.t("Procurar dispositivos"),
            subtitle: adapter.discovering ? I18n.t("Dispositivos novos aparecem abaixo") : I18n.t("Para parear um dispositivo novo"),
            hint: adapter.discovering ? I18n.t("⏎ parar") : I18n.t("⏎ procurar")
        });

        // Paired ones always; new ones only while searching (with a name: nameless ones are noise).
        const devices = adapter.devices.values
            .filter(d => d.paired || (adapter.discovering && d.deviceName))
            .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name));

        if (devices.length > 0) list.push({ key: "label:devices", type: "label", title: I18n.t("Dispositivos") });
        for (const dev of devices) {
            const busy = dev.pairing || dev.state === BluetoothDeviceState.Connecting
                || dev.state === BluetoothDeviceState.Disconnecting;
            list.push({
                key: "bt:" + dev.address, type: "action", kind: "bt", device: dev,
                icon: dev.connected ? "bluetooth-connected" : "bluetooth",
                title: dev.name || dev.address,
                subtitle: [
                    dev.pairing ? I18n.t("Pareando…")
                        : dev.state === BluetoothDeviceState.Connecting ? I18n.t("Conectando…")
                        : dev.state === BluetoothDeviceState.Disconnecting ? I18n.t("Desconectando…")
                        : dev.connected ? I18n.t("Conectado") : dev.paired ? I18n.t("Pareado") : I18n.t("Novo"),
                    dev.batteryAvailable ? I18n.t("bateria %1%", Math.round(dev.battery * 100)) : ""
                ].filter(t => t).join(" · "),
                hint: busy ? "" : dev.connected ? I18n.t("⏎ desconectar   ⌦ esquecer")
                    : dev.paired ? I18n.t("⏎ conectar   ⌦ esquecer") : I18n.t("⏎ parear")
            });
        }
        return list;
    }

    // --- Energia: power profile (+ battery on laptops) ---
    function profileLabel(name: string): string {
        return I18n.t(({ "power-saver": "Economia", "balanced": "Equilibrado", "performance": "Desempenho" })[name] ?? name);
    }

    function profileIcon(name: string): string {
        return ({ "power-saver": "leaf", "balanced": "gauge", "performance": "rocket" })[name] ?? "gauge";
    }

    // seconds → "1 h 20 min" / "45 min"
    function duration(seconds: real): string {
        const m = Math.round(seconds / 60), h = Math.floor(m / 60);
        return h > 0 ? I18n.t("%1 h %2 min", h, m % 60) : I18n.t("%1 min", m);
    }

    function powerRows(): var {
        const list = [
            { key: "label:profile", type: "label", title: I18n.t("Perfil de energia") },
            {
                key: "choice:powerProfile", type: "choice", style: "tiles", kind: "powerProfile",
                current: Power.profile,
                options: Power.names.map(n => ({ value: n, label: profileLabel(n), icon: profileIcon(n) }))
            }
        ];
        if (Power.degradation) list.push({
            key: "note:degraded", type: "note",
            title: Power.degradation === "temperature"
                ? I18n.t("O desempenho está sendo reduzido: temperatura alta.")
                : I18n.t("O desempenho está sendo reduzido: notebook no colo.")
        });
        for (const h of Power.holds) list.push({
            key: "note:hold:" + h.app, type: "note",
            title: I18n.t("%1 está pedindo o perfil %2", h.app, profileLabel(h.profile)) + (h.reason ? ` (${h.reason})` : "")
        });

        if (Power.hasBattery) {
            const b = Power.battery;
            const charging = b.state === UPowerDeviceState.Charging;
            const parts = [
                Math.round(b.percentage * 100) + "%",
                charging ? I18n.t("carregando")
                    : b.state === UPowerDeviceState.FullyCharged ? I18n.t("carregada")
                    : I18n.t("na bateria"),
                charging && b.timeToFull > 0 ? I18n.t("cheia em %1", duration(b.timeToFull))
                    : !charging && b.timeToEmpty > 0 ? I18n.t("%1 restantes", duration(b.timeToEmpty)) : ""
            ].filter(t => t);
            list.push({ key: "label:battery", type: "label", title: I18n.t("Bateria") });
            list.push({ key: "note:battery", type: "note", title: parts.join(" · ") });
        }

        // Inactivity (services/Idle.qml → hypridle)
        const idleChoice = (name, icon, title, current, options) => ({
            key: "choice:idle:" + name, type: "choice", style: "select", kind: "idle:" + name, icon: icon, title: title,
            current: String(current),
            options: options.map(m => ({ value: String(m), label: Idle.label(m) }))
        });
        list.push({ key: "label:idle", type: "label", title: I18n.t("Sem uso") });
        list.push(idleChoice("lock", "lock", I18n.t("Bloquear após"), Idle.lockMinutes, Idle.lockOptions));
        list.push(idleChoice("screenOff", "monitor-off", I18n.t("Desligar as telas após"), Idle.screenOffMinutes, Idle.screenOffOptions));
        list.push(idleChoice("suspend", "moon", I18n.t("Suspender após"), Idle.suspendMinutes, Idle.suspendOptions));
        list.push({
            key: "choice:keepAwake", type: "choice", kind: "keepAwake", icon: "coffee",
            title: I18n.t("Manter acordado"),
            current: Idle.keepAwake ? "on" : "off",
            options: [{ value: "off", label: I18n.t("Desligado") }, { value: "on", label: I18n.t("Ligado") }]
        });
        list.push({
            key: "note:idle", type: "note",
            title: I18n.t("Manter acordado ignora os tempos acima até você desligar (ou reiniciar o shell).")
        });
        return list;
    }

    function setChoice(kind: string, value: string) {
        if (kind === "powerProfile") Power.set(value);
        else if (kind === "keepAwake") Idle.keepAwake = value === "on";
        else if (kind.startsWith("idle:")) Idle.set(kind.slice(5), parseInt(value));
    }

    // ===== Actions on a row (keyboard and mouse use the same ones) =====
    function useRow(row, alt: bool): bool {
        if (!row) return true;
        if (row.type === "choice") {
            stepChoice(row, alt ? -1 : 1);
            return true;
        }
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
        if (row.type === "choice") return stepChoice(row, step);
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
    readonly property string powerProfile: Power.profile
    // And Idle: writes hypridle's config and registers `qs ipc call idle ...`
    readonly property bool keepAwake: Idle.keepAwake
}
