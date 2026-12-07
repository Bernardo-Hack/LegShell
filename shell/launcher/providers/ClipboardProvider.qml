import QtQuick
import qs.launcher
import qs.services
import qs.config

Provider {
    key: "clipboard"
    name: "Clipboard"
    icon: "clipboard"
    shortcut: "Super+V"
    tab: "paste"
    maxInAll: 5
    hint: I18n.t("⏎ copiar   ⇧⏎ colar   ^P fixar   ⌦ apagar")
    canRemoveAll: true
    preview: Component { ClipboardPreview {} }

    readonly property string imageWord: normalize(I18n.t("Imagem"))

    function search(text: string): var {
        const query = normalize(text.trim());
        const matches = e => !query || (e.isImage ? imageWord.includes(query)
                                                  : (e.searchKey ?? normalize(e.text)).includes(query));

        const pinned = Clipboard.pins.filter(matches).map(p => ({
            key: "pin:" + p.id,
            title: p.isImage ? I18n.t("Imagem") : p.text.trim(),
            subtitle: [I18n.t("fixado"), p.isImage ? p.info : ""].filter(t => t).join(" · "),
            icon: "pin",
            hint: I18n.t("⏎ copiar   ⇧⏎ colar   ^P desafixar"),
            pin: p,
            clip: { id: "", isImage: p.isImage, info: p.info, text: p.text, file: Clipboard.pinFile(p) }
        }));

        return pinned.concat(Clipboard.entries
            .filter(matches)
            .map(e => ({
                key: "clip:" + e.id,
                title: e.isImage ? I18n.t("Imagem") : e.text.trim(),
                subtitle: e.isImage ? e.info : "",
                icon: e.isImage ? "image" : "clipboard",
                clip: e
            })));
    }

    function activate(item, alt: bool) {
        if (item.pin) {
            if (alt) Clipboard.pastePin(item.pin);
            else Clipboard.copyPin(item.pin);
        } else if (alt) Clipboard.paste(item.clip.id);
        else Clipboard.copy(item.clip.id);
    }

    function pin(item): bool {
        if (item.pin) Clipboard.unpin(item.pin.id);
        else if (!Clipboard.isPinned(item.clip)) Clipboard.pin(item.clip);
        return true;
    }

    function removeAll() { Clipboard.clear(); }

    function remove(item): bool {
        if (item.pin) Clipboard.unpin(item.pin.id);
        else Clipboard.remove(item.clip.id);
        return true;
    }
}
