import QtQuick
import qs.config
import qs.services

Provider {
    id: root

    hint: I18n.t("→ entrar na página")
    readonly property string pageHint: I18n.t("↑↓ controle   ←→ ajustar   ⏎ usar   esc voltar")
    preview: Component { PagePreview {} }

    function rows(kind: string): var { return []; }

    function focusable(row): bool {
        return !["label", "note", "meters", "markdown"].includes(row.type);
    }

    property int focusRow: -1
    property string pageKind: ""
    readonly property var pageRows: pageKind ? rows(pageKind) : []
    function rowsOf(kind: string): var {
        return kind === pageKind ? pageRows : rows(kind);
    }

    function resetFocus(kind: string) {
        const list = rowsOf(kind);
        focusRow = list.findIndex(r => focusable(r));
        resetOption(list[focusRow]);
    }

    function adjustable(row): bool {
        return ["radius", "fontsize", "opacity", "audio", "brightness", "temperature", "time"].includes(row?.type);
    }

    function isSelect(row): bool {
        if (row?.type !== "choice" || row.style === "tiles" || row.style === "pills") return false;
        return row.style === "select" || (row.options?.length ?? 0) > 2;
    }

    property int focusOption: -1
    function hasOptions(row): bool {
        return (row?.type === "choice" && !isSelect(row)) || row?.optionCursor === true;
    }
    function resetOption(row) {
        focusOption = hasOptions(row) ? Math.max(0, row.options.findIndex(o => o.value === row.current)) : -1;
    }
    function optionStep(list, step: int): var {
        const row = list[focusRow];
        if (!hasOptions(row)) return null;
        const next = focusOption + step;
        if (next >= 0 && next < row.options.length) return { row: focusRow, option: next };
        const besideThird = i => row.third === true && list[i]?.third === true;
        const side = step > 0 ? (row.half === "left" || besideThird(focusRow + 1) ? focusRow + 1 : -1)
                              : (row.half === "right" || besideThird(focusRow - 1) ? focusRow - 1 : -1);
        const other = list[side];
        if (!other || !hasOptions(other)) return null;
        if (!besideThird(side) && other.half !== (step > 0 ? "right" : "left")) return null;
        return { row: side, option: step > 0 ? 0 : other.options.length - 1 };
    }

    property bool holding: false
    function moveHeld(row, dx: int, dy: int) {}

    function hasPage(item): bool {
        return rowsOf(item.kind).some(r => focusable(r));
    }
    function enterPage(item) {
        const row = rowsOf(item.kind)[focusRow];
        if (!row || !focusable(row)) resetFocus(item.kind);
        else resetOption(row);
    }
    function canAdjust(item, step: int): bool {
        if (holding) return true;
        const list = rowsOf(item.kind);
        return adjustable(list[focusRow]) || optionStep(list, step) !== null;
    }
    function focusAt(index: int) {
        if (index !== focusRow) {
            focusRow = index;
            resetOption(pageRows[index]);
        }
        Launcher.inPage = true;
    }

    function navigate(item, step: int) {
        if (holding) return moveHeld(focusedRow(item), 0, step);
        const list = rowsOf(item.kind);
        const n = list.length;
        let i = focusRow;
        for (let tries = 0; tries < n; tries++) {
            i = (i + step + n) % n;
            if (focusable(list[i])) {
                focusRow = i;
                resetOption(list[i]);
                return;
            }
        }
    }

    function focusedRow(item): var {
        return rowsOf(item.kind)[focusRow] ?? null;
    }

    function useRow(row, alt: bool): bool { return true; }

    property var openSections: ({})
    function toggleSection(name: string, isOpen: bool) {
        const open = Object.assign({}, openSections);
        open[name] = !isOpen;
        openSections = open;
    }
    function sectioned(sections: var): var {
        const list = [];
        for (const sec of sections) {
            const open = openSections[sec.name] ?? sec.startOpen ?? false;
            list.push({
                key: "section:" + sec.name, type: "section", kind: "section", section: sec.name,
                icon: sec.icon, title: sec.title, subtitle: sec.subtitle, open
            });
            if (open) list.push(...sec.rows());
        }
        return list;
    }
    Connections {
        target: Launcher
        function onOpenChanged() {
            if (!Launcher.open) root.openSections = {};
        }
    }

    function setChoice(kind: string, value: string) {}
    function adjustRow(row, step: int) {}
    function forgetRow(row): bool { return false; }

    signal selectRequested(string key)

    signal inputRequested(string key)
    function pageNote(kind: string): string { return ""; }
    function submitRow(row, text: string): string { return ""; }
    signal completed(string key, string text)
    function completeRow(row, text: string) {}

    function activate(item, alt: bool) {
        const row = focusedRow(item);
        if (isSelect(row)) {
            selectRequested(row.key);
            return true;
        }
        if (row?.type === "input") {
            inputRequested(row.key);
            return true;
        }
        if (row?.type === "choice" && hasOptions(row)) {
            const option = row.options[focusOption];
            if (option && option.value !== row.current) setChoice(row.kind, option.value);
            return true;
        }
        return useRow(row, alt);
    }
    function adjust(item, step: int) {
        if (holding) return moveHeld(focusedRow(item), step, 0);
        const list = rowsOf(item.kind);
        const to = optionStep(list, step);
        if (to) {
            focusRow = to.row;
            focusOption = to.option;
        } else {
            adjustRow(list[focusRow], step);
        }
    }
    function remove(item): bool { return forgetRow(focusedRow(item)); }
}
