import QtQuick
import qs.launcher
import qs.services

// Seção "Clipboard": histórico do cliphist.
//   Enter = copiar   Shift+Enter = colar direto   Shift+Delete = apagar do histórico
Provider {
    key: "clipboard"
    name: "Clipboard"
    icon: "clipboard"
    maxInAll: 5
    hint: "⏎ copy   ⇧⏎ paste   ⇧⌦ delete"
    preview: Component { ClipboardPreview {} }

    function search(text: string): var {
        const query = normalize(text.trim());

        return Clipboard.entries
            // Busca na prévia que o cliphist guarda (primeiros 100 caracteres)
            .filter(e => !query || (!e.isImage && normalize(e.text).includes(query))
                                || (e.isImage && "imagem".includes(query)))
            .map(e => ({
                key: "clip:" + e.id,
                title: e.isImage ? "Imagem" : e.text.trim(),
                subtitle: e.isImage ? e.info : "",
                icon: e.isImage ? "image" : "clipboard",
                clip: e
            }));
    }

    function activate(item, alt: bool) {
        if (alt) Clipboard.paste(item.clip.id);
        else Clipboard.copy(item.clip.id);
    }

    function remove(item): bool {
        Clipboard.remove(item.clip.id);
        return true;
    }
}
