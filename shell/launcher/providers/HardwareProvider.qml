import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import Quickshell.Networking as Net
import QtQuick
import qs.launcher
import qs.services
import qs.config

PagedProvider {
    id: root

    key: "hardware"
    name: I18n.t("Hardware")
    icon: "cpu"
    shortcut: "Super+X"
    tab: "system"
    maxInAll: 3
    allNeedsQuery: true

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
            .map(c => Object.assign(c, { provider: root }));
    }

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

    function sized(rows: var): var {
        rows.forEach((r, i) => {
            if (rows.length >= 3) r.third = true;
            else r.half = i % 2 === 0 ? "left" : "right";
        });
        return rows;
    }

    function sinkIcon(node, card): string {
        const form = card?.formFactor ?? node?.properties?.["device.form-factor"] ?? "";
        if (form === "headset" || form === "headphone") return "headphones";
        if ((node?.name ?? "").includes("hdmi")) return "monitor";
        return "speaker";
    }

    // Saída, Entrada and Placas desligadas are collapsible; only Saída starts open
    property var openAudio: ({ output: true })

    function audioRows(): var {
        const device = (node, kind, isDefault) => {
            const card = AudioCards.cardOf(node);
            return { key: kind + ":" + node.id, type: "audio", kind, node, isDefault, card,
                     icon: kind === "sink" ? sinkIcon(node, card) : "mic" };
        };
        const inUse = (nodes, current) => [
            I18n.t("%1 dispositivos", nodes.length), current ? I18n.t("em uso: %1", Audio.nodeName(current)) : ""
        ].filter(t => t).join(" · ");
        const list = [];
        const section = (name, icon, title, subtitle) => {
            const open = openAudio[name] === true;
            list.push({ key: "audiosec:" + name, type: "section", kind: "audioSection", section: name, icon, title, subtitle, open });
            return open;
        };
        if (section("output", "speaker", I18n.t("Saída"), inUse(Audio.sinks, Audio.sink)))
            list.push(...sized(Audio.sinks.map(n => device(n, "sink", n === Audio.sink))));
        if (section("input", "mic", I18n.t("Entrada"), inUse(Audio.sources, Audio.source)))
            list.push(...sized(Audio.sources.map(n => device(n, "source", n === Audio.source))));

        const off = AudioCards.cards.filter(c => c.active === "off");
        if (off.length > 0 && !section("off", "cpu", I18n.t("Placas desligadas"),
                                       off.length === 1 ? I18n.t("1 placa") : I18n.t("%1 placas", off.length))) return list;
        off.forEach((c, i) => list.push({
            key: "card:" + c.name, type: "choice", style: "select", kind: "card:" + c.name,
            icon: c.formFactor === "webcam" ? "webcam" : c.formFactor === "headset" ? "headphones" : "audio-lines",
            title: c.description, half: i % 2 === 0 ? "left" : "right",
            current: c.active,
            options: c.profiles.map(p => ({ value: p.name, label: p.name === "off" ? I18n.t("Desligada") : p.description }))
        }));
        return list;
    }

    function displayRows(): var {
        const list = [{ key: "label:brightness", type: "label", title: I18n.t("Brilho") }];
        if (!Brightness.available) list.push({
            key: "note:noddc", type: "note",
            title: I18n.t("Nenhum monitor respondeu ao DDC/CI. Ele precisa estar ligado no menu do monitor, e o ddcutil instalado.")
        });
        list.push(...sized(Brightness.monitors.map(m => ({
            key: "brightness:" + m.connector, type: "brightness", connector: m.connector, model: m.model
        }))));
        return list.concat(nightLightRows());
    }

    function nightLightRows(): var {
        const list = [{ key: "label:night", type: "label", title: I18n.t("Luz noturna") }];

        list.push({
            key: "night:mode", type: "action", kind: "nightMode",
            icon: NightLight.active ? "moon-star" : "moon",
            title: I18n.t("Luz noturna"),
            subtitle: NightLight.status,
            hint: I18n.t("⏎ próximo modo")
        });
        list.push({ key: "night:temperature", type: "temperature" });
        if (NightLight.settings.mode === "auto") {
            list.push({ key: "night:start", type: "time", which: "start", icon: "sunset", title: I18n.t("Começa às"),
                        text: NightLight.formatTime(NightLight.settings.start) });
            list.push({ key: "night:end", type: "time", which: "end", icon: "sunrise", title: I18n.t("Termina às"),
                        text: NightLight.formatTime(NightLight.settings.end) });
        }
        return list;
    }

    property var openNets: ({})
    property var wifiError: ({ name: "", text: "" })
    property var connectingTo: null

    function percentOf(net): int {
        return Math.round(net.signalStrength <= 1 ? net.signalStrength * 100 : net.signalStrength);
    }
    function signalIcon(net): string {
        const s = percentOf(net);
        return s >= 66 ? "wifi" : s >= 33 ? "wifi-high" : s >= 10 ? "wifi-low" : "wifi-zero";
    }
    function securityLabel(net): string {
        const T = Net.WifiSecurityType;
        return ({ [T.Open]: "", [T.Wpa3SuiteB192]: "WPA3", [T.Sae]: "WPA3", [T.Wpa2Eap]: "WPA2 EAP", [T.Wpa2Psk]: "WPA2",
                  [T.WpaEap]: "WPA EAP", [T.WpaPsk]: "WPA", [T.StaticWep]: "WEP", [T.DynamicWep]: "WEP", [T.Leap]: "LEAP",
                  [T.Owe]: "OWE" })[net.security] ?? "";
    }
    function isEnterprise(net): bool {
        const T = Net.WifiSecurityType;
        return [T.Wpa2Eap, T.WpaEap, T.Wpa3SuiteB192, T.Leap, T.DynamicWep].includes(net.security);
    }
    function netOpen(net): bool {
        return openNets[net.name] ?? net.connected;
    }
    function needsPassword(net): bool {
        return !net.known && net.security !== Net.WifiSecurityType.Open && !isEnterprise(net);
    }
    function failText(reason): string {
        const R = Net.ConnectionFailReason;
        return ({
            [R.NoSecrets]: I18n.t("Senha incorreta ou faltando"),
            [R.WifiAuthTimeout]: I18n.t("A autenticação expirou: confira a senha"),
            [R.WifiClientDisconnected]: I18n.t("A conexão caiu"),
            [R.WifiClientFailed]: I18n.t("A conexão falhou"),
            [R.WifiNetworkLost]: I18n.t("A rede saiu do alcance")
        })[reason] ?? I18n.t("Não foi possível conectar");
    }

    function networkRows(): var {
        const list = [{ key: "meters", type: "meters" }];

        const wired = Network.devices.filter(d => d.type === Net.DeviceType.Wired);
        const wifi = Network.devices.filter(d => d.type === Net.DeviceType.Wifi);
        const on = Net.Networking.wifiEnabled;
        const pair = wired.length === 1 && wifi.length > 0;

        list.push({ key: "label:conn", type: "label", title: I18n.t("Conexões") });
        for (const dev of wired) list.push({
            key: "wired:" + dev.name, type: "action", kind: "wired", device: dev, half: pair ? "left" : undefined,
            icon: dev.connected ? "ethernet-port" : "unplug",
            title: I18n.t("Cabo · %1", dev.name),
            subtitle: [
                dev.connected ? I18n.t("conectado") : I18n.t("desconectado"),
                dev.connected && Network.device === dev ? Network.ipAddress : "",
                dev.connected && dev.linkSpeed > 0 ? `${dev.linkSpeed} Mb/s` : "",
                dev.connected && Network.device === dev && Network.limited ? I18n.t("sem internet") : ""
            ].filter(t => t).join(" · "),
            hint: ""
        });

        if (wifi.length > 0) list.push({
            key: "wifi:toggle", type: "action", kind: "wifiToggle", half: pair ? "right" : undefined,
            icon: on ? "wifi" : "wifi-off",
            title: I18n.t("Wi-Fi"),
            subtitle: !Net.Networking.wifiHardwareEnabled ? I18n.t("bloqueado (botão/rfkill)")
                : on ? I18n.t("ligado · procurando redes") : I18n.t("desligado"),
            hint: "",
            toggle: on
        });

        if (wifi.length > 0 && on) {
            const networks = [];
            for (const dev of wifi)
                for (const net of dev.networks.values)
                    if (net.name) networks.push(net);
            networks.sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength));

            if (networks.length > 0) list.push({ key: "label:wifi", type: "label", title: I18n.t("Redes Wi-Fi") });
            for (const net of networks) {
                const open = net.security === Net.WifiSecurityType.Open;
                const busy = net.state === Net.ConnectionState.Connecting ? I18n.t("conectando…")
                    : net.state === Net.ConnectionState.Disconnecting ? I18n.t("desconectando…") : "";
                list.push({
                    key: "wifinet:" + net.name, type: "section", kind: "wifiSection", network: net,
                    icon: signalIcon(net), title: net.name, open: netOpen(net),
                    subtitle: [
                        busy || (net.connected ? I18n.t("conectada") : net.known ? I18n.t("salva") : open ? I18n.t("aberta") : I18n.t("protegida")),
                        securityLabel(net), percentOf(net) + "%"
                    ].filter(t => t).join(" · ")
                });
                if (!netOpen(net)) continue;
                list.push(...networkOptions(net));
            }
        }

        list.push({
            key: "nmtui", type: "action", kind: "nmtui", icon: "settings-2", muted: true,
            title: I18n.t("Configurações avançadas…"),
            subtitle: I18n.t("rede oculta, IP fixo, rede empresarial (EAP): nmtui"),
            hint: I18n.t("⏎ abrir")
        });
        return list;
    }

    function networkOptions(net): var {
        const base = "wifinet:" + net.name + ":";
        const auto = Network.autoconnect[net.name];
        const autoRow = half => ({
            key: base + "auto", type: "action", kind: "wifiAuto", network: net, half, muted: true,
            icon: "refresh-cw", title: I18n.t("Conectar automaticamente"), subtitle: "", hint: "",
            toggle: auto?.on ?? true
        });
        const forgetRow = half => ({
            key: base + "forget", type: "action", kind: "wifiForget", network: net, half, muted: true,
            icon: "trash-2", title: I18n.t("Esquecer esta rede"), subtitle: "",
            hint: I18n.t("⏎ esquecer")
        });
        if (net.connected) return [{
            key: base + "disconnect", type: "action", kind: "wifiDisconnect", network: net, half: "left", muted: true,
            icon: "wifi-off", title: I18n.t("Desconectar"),
            subtitle: Network.wifiNetwork === net && Network.ipAddress ? `IP ${Network.ipAddress}` : "",
            hint: I18n.t("⏎ desconectar")
        }, autoRow("right"), forgetRow("left")];
        if (net.known) return [{
            key: base + "connect", type: "action", kind: "wifiConnect", network: net, half: "left", muted: true,
            icon: "wifi", title: I18n.t("Conectar"), subtitle: "", hint: I18n.t("⏎ conectar")
        }, autoRow("right"), forgetRow("left")];
        if (isEnterprise(net)) return [{
            key: base + "eap", type: "note",
            title: I18n.t("Rede empresarial (EAP): conecte pelas Configurações avançadas (nmtui).")
        }];
        if (!needsPassword(net)) return [{
            key: base + "connect", type: "action", kind: "wifiConnect", network: net, muted: true,
            icon: "wifi", title: I18n.t("Conectar"), subtitle: I18n.t("rede aberta: sem senha"), hint: I18n.t("⏎ conectar")
        }];
        return [{
            key: base + "password", type: "input", kind: "wifiPassword", network: net, password: true,
            icon: "lock", title: I18n.t("Senha"), value: "", placeholder: "",
            hint: I18n.t("⏎ conectar"),
            error: wifiError.name === net.name ? wifiError.text : ""
        }];
    }

    function toggleNetwork(net) {
        const open = Object.assign({}, openNets);
        open[net.name] = !netOpen(net);
        openNets = open;
        if (!open[net.name] || !needsPassword(net)) return;
        const key = "wifinet:" + net.name + ":password";
        Qt.callLater(() => {
            const i = pageRows.findIndex(r => r.key === key);
            if (i < 0) return;
            focusRow = i;
            resetOption(pageRows[i]);
            inputRequested(key);
        });
    }

    function connectWith(net, password: string) {
        wifiError = { name: "", text: "" };
        connectingTo = net;
        if (password) net.connectWithPsk(password);
        else net.connect();
    }

    Connections {
        target: root.connectingTo
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) {
            root.wifiError = { name: root.connectingTo.name, text: root.failText(reason) };
            const open = Object.assign({}, root.openNets);
            open[root.connectingTo.name] = true;
            root.openNets = open;
        }
        function onConnectedChanged() {
            if (root.connectingTo?.connected) root.wifiError = { name: "", text: "" };
        }
    }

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

    function profileLabel(name: string): string {
        return I18n.t(({ "power-saver": "Economia", "balanced": "Equilibrado", "performance": "Desempenho" })[name] ?? name);
    }

    function profileIcon(name: string): string {
        return ({ "power-saver": "leaf", "balanced": "gauge", "performance": "rocket" })[name] ?? "gauge";
    }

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

        const idleChoice = (name, icon, title, current, options, half) => ({
            key: "choice:idle:" + name, type: "choice", style: "select", kind: "idle:" + name, icon: icon, title: title, half,
            current: String(current),
            options: options.map(m => ({ value: String(m), label: Idle.label(m) }))
        });
        list.push({ key: "label:idle", type: "label", title: I18n.t("Sem uso") });
        list.push(idleChoice("lock", "lock", I18n.t("Bloquear após"), Idle.lockMinutes, Idle.lockOptions, "left"));
        list.push(idleChoice("screenOff", "monitor-off", I18n.t("Desligar as telas após"), Idle.screenOffMinutes, Idle.screenOffOptions, "right"));
        list.push(idleChoice("suspend", "moon", I18n.t("Suspender após"), Idle.suspendMinutes, Idle.suspendOptions, "left"));
        list.push({
            key: "choice:keepAwake", type: "choice", kind: "keepAwake", icon: "coffee", half: "right",
            title: I18n.t("Manter acordado"),
            current: Idle.keepAwake ? "on" : "off",
            options: [{ value: "off", label: I18n.t("Desligado") }, { value: "on", label: I18n.t("Ligado") }]
        });
        return list;
    }

    function setChoice(kind: string, value: string) {
        if (kind.startsWith("card:")) AudioCards.setProfile(kind.slice(5), value);
        else if (kind === "powerProfile") Power.set(value);
        else if (kind === "keepAwake") Idle.keepAwake = value === "on";
        else if (kind.startsWith("idle:")) Idle.set(kind.slice(5), parseInt(value));
    }

    function useRow(row, alt: bool): bool {
        if (!row) return true;
        switch (row.kind) {
        case "sink":
        case "source":
            if (alt) toggleMute(row.node);
            else if (row.isDefault && row.card) selectRequested(row.key);
            else if (row.kind === "sink") Audio.setDefaultSink(row.node);
            else Audio.setDefaultSource(row.node);
            return true;
        case "wired":
            return true;
        case "nmtui":
            Run.terminal(["nmtui"], false);
            return false;
        case "wifiToggle":
            Net.Networking.wifiEnabled = !Net.Networking.wifiEnabled;
            return true;
        case "audioSection": {
            const open = Object.assign({}, openAudio);
            open[row.section] = !open[row.section];
            openAudio = open;
            return true;
        }
        case "wifiSection":
            toggleNetwork(row.network);
            return true;
        case "wifiConnect":
            connectWith(row.network, "");
            return true;
        case "wifiDisconnect":
            row.network.disconnect();
            return true;
        case "wifiAuto":
            Network.setAutoconnect(row.network.name, !row.toggle);
            return true;
        case "wifiForget":
            row.network.forget();
            return true;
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
        else if (row.type === "brightness") Brightness.change(row.connector, step * 5);
        else if (row.type === "temperature") NightLight.changeTemperature(step);
        else if (row.type === "time") NightLight.changeTime(row.which, step);
    }

    function submitRow(row, text: string): string {
        if (row?.kind !== "wifiPassword") return "";
        if (text.length < 8 || text.length > 63) return I18n.t("A senha do Wi-Fi tem de 8 a 63 caracteres");
        connectWith(row.network, text);
        return "";
    }

    function forgetRow(row): bool {
        if ((row?.kind === "wifiSection" || row?.kind === "wifiForget") && row.network.known) {
            row.network.forget();
            return true;
        }
        if (row?.kind === "bt" && row.device.paired) {
            row.device.forget();
            return true;
        }
        return false;
    }

    function setNodeVolume(node, value: real) { Audio.setNodeVolume(node, value); }
    function toggleMute(node) { Audio.toggleNodeMute(node); }

    Connections {
        target: Launcher
        function onOpenChanged() {
            if (!Launcher.open && root.adapter?.discovering) root.adapter.discovering = false;
            for (const dev of Network.devices.filter(d => d.type === Net.DeviceType.Wifi))
                dev.scannerEnabled = Launcher.open;
            if (!Launcher.open) {
                root.openNets = {};
                root.openAudio = { output: true };
                root.wifiError = { name: "", text: "" };
            }
        }
    }

    Binding {
        target: AudioCards
        property: "watching"
        value: Launcher.open && root.pageKind === "audio"
    }

    onPageKindChanged: {
        if (pageKind === "network" && Network.devices.some(d => d.type === Net.DeviceType.Wifi)) Network.refreshAutoconnect();
    }

    readonly property bool brightnessAvailable: Brightness.available
    readonly property bool nightLightActive: NightLight.active
    readonly property string powerProfile: Power.profile
    readonly property bool keepAwake: Idle.keepAwake
}
