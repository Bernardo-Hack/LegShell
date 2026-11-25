pragma Singleton

import Quickshell
import QtQuick
import qs.launcher
import qs.launcher.providers

// Launcher estilo Spotlight: várias seções ("provedores") numa busca só.
//   Super+1 = All (tudo junto)   Super+2, Super+3... = só uma seção
Singleton {
    id: root

    property bool open: false

    // 0 = Tudo; N = só providers[N - 1]
    property int filter: 0

    // ===== Seções =====
    // A ORDEM aqui define o número da aba: a 1ª seção é a aba 2 (Super+2), a 2ª é
    // a aba 3... (a aba 1 é sempre o All).
    // Seção nova = um arquivo em launcher/providers/ + uma linha aqui.
    readonly property list<Provider> providers: [
        AppsProvider {},
        ClipboardProvider {},
        NotificationsProvider {}
    ]

    function show(filterIndex: int) {
        filter = filterIndex;
        open = true;
    }

    // Abre direto numa seção pelo identificador ("apps", "clipboard"...),
    // não importa a posição dela na lista.
    function showSection(key: string) {
        const i = providers.findIndex(p => p.key === key);
        show(i >= 0 ? i + 1 : 0); // não achou → abre no Tudo
    }

    // Abre na seção; se o launcher já está aberto NELA, fecha (botões/atalhos de toggle).
    function toggleSection(key: string) {
        const i = providers.findIndex(p => p.key === key);
        if (open && filter === i + 1) close();
        else showSection(key);
    }

    function toggle() {
        if (open) close();
        else show(0);
    }

    function close() {
        open = false;
    }

    // Escolhe o filtro (0 = All, N = providers[N - 1]); repetir o mesmo volta pro All.
    function toggleFilter(n: int) {
        if (n < 0 || n > providers.length) return;
        filter = (filter === n) ? 0 : n;
    }

    // Super+1..9 → aba 1..9. As abas são numeradas a partir de 1:
    //   1 = All (filtro 0), 2 = primeira seção (filtro 1), 3 = segunda...
    function selectTab(number: int) {
        toggleFilter(number - 1);
    }

    // ←/→: anda pra seção vizinha (Tudo → Apps → Clipboard → Tudo...)
    function cycleFilter(step: int) {
        const total = providers.length + 1; // +1 por causa do "Tudo"
        filter = (filter + step + total) % total;
    }

    // ===== Resultados =====
    // Lista "achatada" pro ListView: no modo Tudo, cada seção vem com um
    // cabeçalho (header: true) seguido dos itens dela.
    function results(text: string): var {
        const list = [];
        providers.forEach((provider, i) => {
            if (filter !== 0 && filter !== i + 1) return;

            let items = provider.search(text);
            if (filter === 0) items = items.slice(0, provider.maxInAll);
            if (items.length === 0) return;

            if (filter === 0)
                list.push({ key: "header:" + provider.name, header: true, title: provider.name, icon: provider.icon, providerIndex: i });

            for (const item of items)
                list.push(Object.assign({ header: false, providerIndex: i }, item));
        });
        return list;
    }

    function activate(item, alt: bool) {
        if (!item || item.header) return;
        providers[item.providerIndex].activate(item, alt);
        close();
    }

    function remove(item): bool {
        if (!item || item.header) return false;
        return providers[item.providerIndex].remove(item);
    }

    // ===== Submap do Hyprland =====
    // Com o launcher aberto, o Hyprland entra no submap "qs-launcher" (definido no
    // seu binds.lua), que quase não tem atalhos: assim o Super+1/Super+2 chega
    // aqui em vez de trocar de monitor.
    onOpenChanged: {
        // Relê o histórico do clipboard a cada abertura (quem grava é o cliphist.service)
        if (open) Clipboard.refresh();

        const submap = open ? "qs-launcher" : "reset";
        Quickshell.execDetached(["hyprctl", "eval", `hl.dispatch(hl.dsp.submap("${submap}"))`]);
    }

    // Segurança: se a shell reiniciou com o launcher aberto, o Hyprland ficaria
    // preso no submap (sem seus atalhos). Ao iniciar, sai dele se for o caso.
    Component.onCompleted: {
        Quickshell.execDetached(["hyprctl", "eval",
            'if hl.get_current_submap() == "qs-launcher" then hl.dispatch(hl.dsp.submap("reset")) end']);
    }
}
