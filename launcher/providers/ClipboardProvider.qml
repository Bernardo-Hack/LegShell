import QtQuick
import qs.launcher
import qs.services
import qs.config

// "Clipboard" section: the cliphist history.
//   Enter = copy   Shift+Enter = paste directly   Delete = delete from history
//   Shift+Delete twice = delete the whole history
Provider {
    key: "clipboard"
    name: "Clipboard"
    icon: "clipboard"
    shortcut: "Super+V"
    tab: "paste"    // shares "Colar" with Emojis
    maxInAll: 5
    hint: I18n.t("⏎ copiar   ⇧⏎ colar   ⌦ apagar   ⇧⌦ apagar tudo")
    canRemoveAll: true
    preview: Component { ClipboardPreview {} }

    function search(text: string): var {
        const query = normalize(text.trim());

        return Clipboard.entries
            // Searches the preview cliphist stores (first 100 characters)
            .filter(e => !query || (!e.isImage && normalize(e.text).includes(query))
                                || (e.isImage && normalize(I18n.t("Imagem")).includes(query)))
            .map(e => ({
                key: "clip:" + e.id,
                title: e.isImage ? I18n.t("Imagem") : e.text.trim(),
                subtitle: e.isImage ? e.info : "",
                icon: e.isImage ? "image" : "clipboard",
                clip: e
            }));
    }

    function activate(item, alt: bool) {
        if (alt) Clipboard.paste(item.clip.id);
        else Clipboard.copy(item.clip.id);
    }

    function removeAll() { Clipboard.clear(); }

    function remove(item): bool {
        Clipboard.remove(item.clip.id);
        return true;
    }
}
