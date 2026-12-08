import Quickshell
import Quickshell.Io
import QtQuick
import qs.launcher
import qs.services
import qs.config
import "../../config/TimeUtil.js" as TimeUtil

Provider {
    id: root

    key: "emoji"
    name: "Emojis"
    icon: "smile"
    shortcut: "Super+."
    tab: "paste"
    maxInAll: 4
    allNeedsQuery: true
    hint: I18n.t("⏎ colar   ⇧⏎ copiar")
    preview: Component { EmojiPreview {} }

    FileView {
        id: data
        path: Quickshell.shellPath("assets/emoji.json")
    }
    readonly property var emojis: {
        try {
            return JSON.parse(data.text()).map((e, i) => Object.assign({}, e, {
                index: i,
                keys: Object.keys(e.name).map(lang => {
                    const name = root.normalize(e.name[lang]);
                    const keywords = root.normalize((e.keywords[lang] ?? []).join(" "));
                    return { name, keywords, nameWords: name.split(/[\s:,]+/), keywordWords: keywords.split(" ") };
                })
            }));
        } catch (err) {
            return [];
        }
    }

    FileView {
        id: recentFile
        path: Quickshell.statePath("emoji.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: recent
            property list<string> used: []
        }
    }

    function remember(emoji: string) {
        recent.used = [emoji, ...recent.used.filter(e => e !== emoji)].slice(0, 24);
    }

    function score(e, query: string): int {
        return Math.max(...e.keys.map(k => scoreIn(k, query)));
    }

    function scoreIn(k, query: string): int {
        if (k.name === query) return 100;
        if (k.name.startsWith(query)) return 80;
        if (k.nameWords.some(w => w.startsWith(query))) return 60;
        if (k.keywordWords.some(w => w.startsWith(query))) return 40;
        if (k.name.includes(query) || k.keywords.includes(query)) return 20;
        return 0;
    }

    function localized(e, field: string): var {
        return e[field][I18n.language] ?? e[field].en;
    }

    function item(e): var {
        return {
            key: "emoji:" + e.index,
            glyph: e.emoji,
            title: TimeUtil.capitalize(localized(e, "name")),
            subtitle: I18n.t(groupNames[e.group] ?? e.group),
            keywords: localized(e, "keywords"),
            emoji: e
        };
    }

    readonly property var groupNames: ({
        "smileys-emotion": "Carinhas e emoções", "people-body": "Pessoas e corpo",
        "animals-nature": "Animais e natureza", "food-drink": "Comida e bebida",
        "travel-places": "Viagens e lugares", activities: "Atividades", objects: "Objetos",
        symbols: "Símbolos", flags: "Bandeiras"
    })

    function search(text: string): var {
        const query = normalize(text.trim());
        if (!query) {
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
