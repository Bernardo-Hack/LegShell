import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- choice drawn as ONE line: title on the left, a drop-down on the right ---
// row: { title, icon, kind, current, style: "select", options: [{ value, label, swatch? }] }
// (swatch: colors shown as a ColorSwatch on the button and in the list)
// ⏎ or a click opens the list (a PopupMenu, like
// the tray's menus), where ↑/↓ ⏎ pick and esc closes.
PageRow {
    id: select
    body: selectBody

    readonly property bool open: menu.visible
    readonly property var options: row?.options ?? []
    readonly property var currentOption: options.find(o => o.value === row?.current) ?? null

    function toggleMenu() {
        select.provider.focusAt(rowIndex);
        menu.toggle(options.map(o => ({
            text: o.label,
            value: o.value,
            buttonType: QsMenuButtonType.RadioButton,
            checked: o.value === row.current,
            swatch: o.swatch
        })), selectButton);
    }

    function pick(value) {
        select.provider.focusAt(rowIndex);
        select.provider.setChoice(row.kind, value);
    }

    RowLayout {
        id: selectBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        Icon { name: select.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
        BarText { Layout.fillWidth: true; text: select.row?.title ?? ""; elide: Text.ElideRight }

        // The button: current value + ▾
        Rectangle {
            id: selectButton
            implicitWidth: Math.max(96, buttonContent.implicitWidth + Theme.spacing.md * 2)
            implicitHeight: Theme.font.size.normal + 12
            radius: Theme.radius.pill(height)
            color: buttonMouse.containsMouse || select.open ? Qt.alpha(Theme.colors.primary, 0.25) : Qt.alpha(Theme.colors.primary, 0.12)
            border.width: select.open ? 1 : 0
            border.color: Theme.colors.primary
            Behavior on color { ColorAnim { duration: Theme.anim.fast } }

            RowLayout {
                id: buttonContent
                anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.sm }
                spacing: Theme.spacing.xs
                ColorSwatch {
                    visible: select.currentOption?.swatch !== undefined
                    small: true
                    colors: select.currentOption?.swatch ?? null
                }
                BarText {
                    Layout.fillWidth: true
                    text: select.currentOption?.label ?? ""
                    color: Theme.colors.primary
                    font.pixelSize: Theme.font.size.normal
                }
                Icon { name: select.open ? "chevron-up" : "chevron-down"; size: 14; color: Theme.colors.primary }
            }

            MouseArea {
                id: buttonMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: select.toggleMenu()
            }
        }
    }

    // The list: the shell's menu (components/PopupMenu), the same as the
    // tray icons' menus. Its own window, so the page's scrolling area
    // can't cut it off; a click outside closes it.
    PopupMenu {
        id: menu
        onChosen: entry => select.pick(entry.value)
        // While open, the launcher hands it its keys (↑↓ ⏎ esc)
        onVisibleChanged: {
            if (visible) Launcher.menu = menu;
            else if (Launcher.menu === menu) Launcher.menu = null;
        }
    }
    // ⏎ on this row (from the launcher)
    Connections {
        target: select.provider
        ignoreUnknownSignals: true   // only PagedProviders have it
        function onSelectRequested(key) { if (key === select.row?.key) select.toggleMenu(); }
    }

    // Leaving the page / closing the launcher closes the list too
    Connections {
        target: Launcher
        function onInPageChanged() { if (!Launcher.inPage) menu.close(); }
        function onOpenChanged() { menu.close(); }
    }
}
