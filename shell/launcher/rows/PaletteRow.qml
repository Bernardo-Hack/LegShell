import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- palette: name + color swatches, read from its JSON file ---
PageRow {
    id: pal
    body: palBody
    clickable: true
    onActivated: pal.provider.useRow(pal.row, false)

    // The palette's colors in the current mode (dark/light)
    property var colors: ({})
    FileView {
        // (no name yet while the row is being created: read nothing)
        path: pal.row?.name ? Quickshell.shellPath(`theme/palettes/${pal.row.name}.json`) : ""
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

        // Swatches: background with the 3 accent colors on it
        ColorSwatch {
            colors: pal.colors.mSurface ? {
                surface: pal.colors.mSurface, primary: pal.colors.mPrimary,
                secondary: pal.colors.mSecondary, tertiary: pal.colors.mTertiary
            } : null
        }

        BarText {
            Layout.fillWidth: true
            text: pal.row?.name ?? ""
            elide: Text.ElideRight
        }
        Icon {
            visible: pal.row?.active ?? false
            name: "circle-check"
            size: 16
            color: Theme.colors.primary
        }
    }
}
