import QtQuick
import qs.config
import qs.services

// Base for "paged" sections (Hardware, Configurações):
//   left list  = categories (what search() returns, each with a "kind")
//   preview    = the category's PAGE: a list of rows (rows(kind)), drawn by PagePreview
//
// The launcher's cursor goes INTO the page with → or ⏎ (Launcher.inPage), and
// back to the list with ← or esc. Keys inside the page:
//   ↑/↓     pick a control (focusRow)        ←/→   adjust it (adjustRow; on a
//   ⏎ / ⇧⏎   use it (useRow; on a select: open its list)                        control that doesn't adjust,
//   ⌦        forget/delete it (forgetRow)          ← goes back to the list)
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

    // Called by the page when the category changes: focus its first control.
    function resetFocus(kind: string) {
        focusRow = rows(kind).findIndex(r => focusable(r));
    }

    // Row types ←/→ change (the others: ← goes back to the list)
    function adjustable(row): bool {
        return ["choice", "radius", "fontsize", "opacity", "audio", "brightness", "temperature", "time"].includes(row?.type);
    }

    // ===== Launcher hooks for the cursor =====
    function hasPage(item): bool {
        return rows(item.kind).some(r => focusable(r));
    }
    // Going in: stays on the control it was on (if it's still there), else the first one
    function enterPage(item) {
        const row = rows(item.kind)[focusRow];
        if (!row || !focusable(row)) resetFocus(item.kind);
    }
    function canAdjust(item): bool {
        return adjustable(focusedRow(item));
    }
    // Mouse over / click on a control: the cursor goes there
    function focusAt(index: int) {
        focusRow = index;
        Launcher.inPage = true;
    }

    // ↑/↓ inside the page
    function navigate(item, step: int) {
        const list = rows(item.kind);
        const n = list.length;
        let i = focusRow;
        for (let tries = 0; tries < n; tries++) {
            i = (i + step + n) % n;
            if (focusable(list[i])) {
                focusRow = i;
                return;
            }
        }
    }

    function focusedRow(item): var {
        return rows(item.kind)[focusRow] ?? null;
    }

    // ===== Actions on a row (keyboard and mouse use the same ones) =====
    // useRow returns false to CLOSE the launcher (e.g. it opened a terminal).
    function useRow(row, alt: bool): bool { return true; }

    // "choice" rows ({ kind, current, options: [{ value, label }] }): the page's
    // buttons call setChoice; ⏎ / ←→ go to the next / previous option (stepChoice).
    function setChoice(kind: string, value: string) {}
    function stepChoice(row, step: int) {
        const values = row.options.map(o => o.value);
        setChoice(row.kind, values[(values.indexOf(row.current) + step + values.length) % values.length]);
    }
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
        return useRow(row, alt);
    }
    function adjust(item, step: int) { adjustRow(focusedRow(item), step); }
    function remove(item): bool { return forgetRow(focusedRow(item)); }
}
