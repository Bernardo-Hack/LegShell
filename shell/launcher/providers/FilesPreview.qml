import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components

ColumnLayout {
    id: root

    property var entry

    readonly property string path: entry?.path ?? ""
    readonly property bool isImage: entry?.icon === "file-image"

    property var info: null
    onPathChanged: {
        info = null;
        stat.running = false;
        if (!path) return;
        stat.forPath = path;
        stat.running = true;
    }
    Process {
        id: stat
        property string forPath: ""
        command: ["stat", "--format", "%s %Y", forPath]
        stdout: StdioCollector {
            onStreamFinished: {
                if (stat.forPath !== root.path) return;
                const [size, time] = text.trim().split(" ").map(Number);
                if (!isNaN(size)) root.info = { size, time: new Date(time * 1000) };
            }
        }
    }

    function sizeText(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1000 && i < units.length - 1) { bytes /= 1000; i++; }
        const n = i === 0 ? String(bytes) : bytes.toFixed(1);
        return (Preferences.language === "en" ? n : n.replace(".", ",")) + " " + units[i];
    }

    spacing: Theme.spacing.md

    Item { Layout.fillHeight: true }

    Image {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: Math.min(root.width, 320)
        Layout.preferredHeight: 200
        visible: root.isImage && status === Image.Ready
        source: root.isImage ? "file://" + root.path : ""
        sourceSize: Qt.size(640, 400)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }

    Icon {
        Layout.alignment: Qt.AlignHCenter
        visible: !root.isImage
        name: root.entry?.icon ?? "file"
        size: 64
        color: Theme.colors.primary
    }

    BarText {
        Layout.fillWidth: true
        text: root.entry?.title ?? ""
        font.pixelSize: Theme.font.size.large + 2
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WrapAnywhere
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    BarText {
        Layout.fillWidth: true
        text: root.entry?.subtitle ?? ""
        bold: false
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WrapAnywhere
        color: Theme.colors.surfaceVariantText
    }

    BarText {
        Layout.fillWidth: true
        visible: root.info !== null
        text: root.info
            ? (root.entry?.isDir ? "" : root.sizeText(root.info.size) + "   ·   ")
              + root.info.time.toLocaleString(Qt.locale(Preferences.language === "en" ? "en_US" : "pt_BR"), Locale.ShortFormat)
            : ""
        bold: false
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theme.font.size.small
        color: Theme.colors.outline
    }

    Item { Layout.fillHeight: true }
}
