import Quickshell
import Quickshell.Io
import QtQuick
import qs.launcher
import qs.services
import qs.config
import "../../config/TimeUtil.js" as TimeUtil

// "Emojis" section (Super+.): search by name or keyword (in English, like the
// data). Without a search, the ones you used last come first.
//   Enter = paste it into the window   Shift+Enter = only copy
// Data: assets/emoji.json (from Noctalia, MIT — assets/LICENSE-emoji):
//   [{ emoji: "😀", name: "grinning face", keywords: [...], category: "people" }]
Provider {
    id: root

    key: "emoji"
    name: "Emojis"
    icon: "smile"
    shortcut: "Super+."
    tab: "paste"    // shares "Colar" with Clipboard
    maxInAll: 4
    allNeedsQuery: true
    hint: I18n.t("⏎ colar   ⇧⏎ copiar")
    preview: Component { EmojiPreview {} }

    // ===== Data =====
    FileView {
        id: data
        path: Quickshell.shellPath("assets/emoji.json")
    }
    readonly property var emojis: {
        try {
            return JSON.parse(data.text()).map((e, i) => Object.assign({}, e, {
                index: i,
                // searched once here, not on every key press
                nameKey: root.normalize(e.name),
                keywordsKey: root.normalize(e.keywords.join(" ")),
                // (split once here, not for all ~1900 emojis on every keystroke)
                nameWords: root.normalize(e.name).split(" "),
                keywordWords: root.normalize(e.keywords.join(" ")).split(" ")
            }));
        } catch (err) {
            return [];
        }
    }

    // ===== Recents (last used first, up to 24) =====
    FileView {
        id: recentFile
        path: Quickshell.statePath("emoji.json")
        printErrors: false   // doesn't exist until the first emoji is used
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: recent
            property list<string> used: []
        }
    }

    function remember(emoji: string) {
        recent.used = [emoji, ...recent.used.filter(e => e !== emoji)].slice(0, 24);
    }

    // ===== Search =====
    // Higher = more relevant. 0 = no match.
    function score(e, query: string): int {
        if (e.nameKey === query) return 100;
        if (e.nameKey.startsWith(query)) return 80;
        if (e.nameWords.some(w => w.startsWith(query))) return 60;
        if (e.keywordWords.some(w => w.startsWith(query))) return 40;
        if (e.nameKey.includes(query) || e.keywordsKey.includes(query)) return 20;
        return 0;
    }

    function item(e): var {
        return {
            key: "emoji:" + e.index,
            glyph: e.emoji,
            title: TimeUtil.capitalize(e.name),
            subtitle: I18n.t(categoryNames[e.category] ?? e.category),
            emoji: e
        };
    }

    readonly property var categoryNames: ({
        people: "Pessoas", animals: "Animais", nature: "Natureza", food: "Comida",
        activity: "Atividades", travel: "Viagem e lugares", objects: "Objetos",
        symbols: "Símbolos", flags: "Bandeiras"
    })

    function search(text: string): var {
        const query = normalize(text.trim());
        if (!query) {
            // Recents first, then the whole list in its own order
            const used = recent.used;
            const first = used.map(u => emojis.find(e => e.emoji === u)).filter(e => e);
            return first.concat(emojis.filter(e => !used.includes(e.emoji))).map(item);
        }
        return emojis
            .map(e => ({ e, s: score(e, query) }))
            .filter(r => r.s > 0)
            .sort((a, b) => b.s - a.s || a.e.index - b.e.index)
            .map(r => item(r.e));
    }

    function activate(it, alt: bool) {
        remember(it.emoji.emoji);
        if (alt) Clipboard.copyText(it.emoji.emoji);
        else Clipboard.pasteText(it.emoji.emoji);
    }
}
