import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

PageRow {
    id: pal
    body: palBody
    clickable: true
    onActivated: pal.provider.useRow(pal.row, false)

    property var colors: ({})
    FileView {
        path: pal.row?.name ? ColorScheme.palettePath(pal.row.name) : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                pal.colors = JSON.parse(text())[ColorScheme.settings.mode] ?? {};
            } catch (e) {
                pal.colors = {};
            }
        }
    }

    RowLayout {
        id: palBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.md

        ColorSwatch {
            colors: pal.colors.mSurface ? {
                surface: pal.colors.mSurface, primary: pal.colors.mPrimary,
                secondary: pal.colors.mSecondary, tertiary: pal.colors.mTertiary
            } : null
        }

        BarText {
            Layout.fillWidth: true
            text: pal.row?.label ?? pal.row?.name ?? ""
            elide: Text.ElideRight
        }
        PillButton {
            visible: pal.row?.editable ?? false
            text: pal.row?.open ? I18n.t("Fechar") : I18n.t("Editar cores")
            accent: pal.row?.open ? Theme.colors.primary : Theme.colors.surfaceVariantText
            onClicked: {
                pal.provider.focusAt(pal.rowIndex);
                pal.provider.togglePalette(pal.row);
            }
        }
        Icon {
            visible: pal.row?.active ?? false
            name: "circle-check"
            size: 16
            color: Theme.colors.primary
        }
    }
}
