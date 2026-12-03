import QtQuick
import qs.config
import qs.services

// Base for "paged" sections (Hardware, Configurações):
//   left list  = categories (what search() returns, each with a "kind")
//   preview    = the category's PAGE: a list of rows (rows(kind)), drawn by PagePreview
//
// The launcher's cursor goes INTO the page with → or ⏎ (Launcher.inPage), and
// back to the list with ← or esc. Keys inside the page:
//   ↑/↓     pick a control (focusRow), in reading order (left, then right,
//           for rows placed side by side: half: "left" / "right")
//   ←/→     on a choice: move the option cursor (focusOption) — nothing
//           changes until ⏎; past the edge, on into the choice beside it.
//           On a slider/number: adjust it (adjustRow). Elsewhere (or at
//           the left edge): ← goes back to the list
//   ⏎ / ⇧⏎   use it (a choice: apply the option under the cursor; a select:
//           open its list; the rest: useRow)
//   ⌦        forget/delete it (forgetRow)
//
// A subclass fills in: search(), rows(kind) and useRow / adjustRow / forgetRow.
// Row objects: { key, type, ...anything the page/actions need }. See PagePreview
// for the row types it can draw.
Provider {
    id: root

    // On the list / inside the page (the launcher's footer shows one or the other)
    hint: I18n.t("→ entrar na página")
    readonly property string pageHint: I18n.t("↑↓ controle   ←→ ajustar   ⏎ usar   esc voltar")
    preview: Component { PagePreview {} }

    // Rows of a category's page.
    function rows(kind: string): var { return []; }

    // Which row types can get the focus (labels, notes, meters... can't).
    function focusable(row): bool {
        return !["label", "note", "meters"].includes(row.type);
    }

    // ===== Focus inside the page =====
    // Index (in rows()) of the control that ←→ / ⏎ act on (while the cursor is in the page). -1 = none.
    property int focusRow: -1
    // The page on screen (PagePreview sets it), and its rows — kept as a
    // binding: re-made when their data changes, not on every key press / hover
    property string pageKind: ""
    readonly property var pageRows: pageKind ? rows(pageKind) : []
    function rowsOf(kind: string): var {
        return kind === pageKind ? pageRows : rows(kind);
    }

    // Called by the page when the category changes: focus its first control.
    function resetFocus(kind: string) {
        const list = rowsOf(kind);
        focusRow = list.findIndex(r => focusable(r));
        resetOption(list[focusRow]);
    }

    // Row types ←/→ change directly (the others: ← goes back to the list).
    // Choices aren't here: ←/→ walk their options (optionStep).
    function adjustable(row): bool {
        return ["radius", "fontsize", "opacity", "audio", "brightness", "temperature", "time"].includes(row?.type);
    }

    // ===== Option cursor (choice rows, segmented or tiles) =====
    // Which option ⏎ would apply. Starts on the current value.
    // Other rows can have one too (optionCursor: true, with "options"): ⏎
    // then goes to useRow, which reads focusOption (Barra: the widgets)
    property int focusOption: -1
    function hasOptions(row): bool {
        return (row?.type === "choice" && row.style !== "select") || row?.optionCursor === true;
    }
    function resetOption(row) {
        focusOption = hasOptions(row) ? Math.max(0, row.options.findIndex(o => o.value === row.current)) : -1;
    }
    // Where ←/→ (step) would take the cursor: { row, option }, or null (nowhere:
    // ← then goes back to the list). Past the edge of a choice placed side by
    // side with another choice, it goes on into that one.
    function optionStep(list, step: int): var {
        const row = list[focusRow];
        if (!hasOptions(row)) return null;
        const next = focusOption + step;
        if (next >= 0 && next < row.options.length) return { row: focusRow, option: next };
        const side = step > 0 ? (row.half === "left" ? focusRow + 1 : -1)
                              : (row.half === "right" ? focusRow - 1 : -1);
        const other = list[side];
        if (!other || !hasOptions(other) || other.half !== (step > 0 ? "right" : "left")) return null;
        return { row: side, option: step > 0 ? 0 : other.options.length - 1 };
    }

    // ===== Holding something =====
    // A control can take the arrow keys for a while (Barra: a widget picked up
    // to move it): ←/→ and ↑/↓ then go to moveHeld(row, dx, dy), not to the
    // cursor. The subclass sets it and lets go of it.
    property bool holding: false
    function moveHeld(row, dx: int, dy: int) {}

    // ===== Launcher hooks for the cursor =====
    function hasPage(item): bool {
        return rowsOf(item.kind).some(r => focusable(r));
    }
    // Going in: stays on the control it was on (if it's still there), else the first one
    function enterPage(item) {
        const row = rowsOf(item.kind)[focusRow];
        if (!row || !focusable(row)) resetFocus(item.kind);
        else resetOption(row);
    }
    // ←/→ (step) does something here (else ← goes back to the list)
    function canAdjust(item, step: int): bool {
        if (holding) return true;
        const list = rowsOf(item.kind);
        return adjustable(list[focusRow]) || optionStep(list, step) !== null;
    }
    // Mouse over / click on a control: the cursor goes there
    function focusAt(index: int) {
        if (index !== focusRow) {
            focusRow = index;
            resetOption(pageRows[index]);
        }
        Launcher.inPage = true;
    }

    // ↑/↓ inside the page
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

    // ===== Actions on a row (keyboard and mouse use the same ones) =====
    // useRow returns false to CLOSE the launcher (e.g. it opened a terminal).
    function useRow(row, alt: bool): bool { return true; }

    // "choice" rows ({ kind, current, options: [{ value, label }] }): the page's
    // buttons call setChoice; ⏎ applies the option under the cursor (focusOption).
    function setChoice(kind: string, value: string) {}
    function adjustRow(row, step: int) {}
    function forgetRow(row): bool { return false; }

    // ⏎ on a "select" (a choice with style "select"): opens its list. The page
    // draws it, so this asks the page (by the row's key).
    signal selectRequested(string key)

    // ⏎ on an "input" row: the page starts editing it; ⏎ there calls submitRow
    // with the text. Returns "" when it's done, or what's wrong (shown under it).
    signal inputRequested(string key)
    function submitRow(row, text: string): string { return ""; }

    // ===== Launcher hooks (act on the focused control) =====
    function activate(item, alt: bool) {
        const row = focusedRow(item);
        if (row?.type === "choice" && row.style === "select") {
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
