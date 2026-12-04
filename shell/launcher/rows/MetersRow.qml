import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- meters: download / upload / graph / details ---
ColumnLayout {
    property var row
    property int rowIndex
    spacing: Theme.spacing.md

    // Like Noctalia's bar: arrow + speed
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacing.xl

        Repeater {
            model: [
                { icon: "arrow-down", label: I18n.t("Download"), rate: Network.downRate, color: Theme.colors.primary },
                { icon: "arrow-up", label: I18n.t("Upload"), rate: Network.upRate, color: Theme.colors.tertiary }
            ]
            RowLayout {
                required property var modelData
                spacing: Theme.spacing.sm
                Icon { name: modelData.icon; size: 22; color: modelData.color }
                ColumnLayout {
                    spacing: 0
                    BarText {
                        text: modelData.label
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.surfaceVariantText
                    }
                    BarText {
                        text: Network.formatRate(modelData.rate)
                        font.pixelSize: Theme.font.size.large
                    }
                }
            }
        }
    }

    // Last 60 seconds: download filled, upload as a line
    Canvas {
        id: graph
        Layout.fillWidth: true
        implicitHeight: 80

        readonly property var history: Network.history
        readonly property color downColor: Theme.colors.primary
        readonly property color upColor: Theme.colors.tertiary
        onHistoryChanged: requestPaint()
        onDownColorChanged: requestPaint()
        onWidthChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const data = history;
            const n = Network.historyLength;
            if (data.length < 2) return;

            // Scale: the biggest value on screen (at least 10 kB/s, so a
            // quiet network doesn't look like a storm)
            const peak = Math.max(10000, ...data.map(d => Math.max(d.down, d.up)));
            const x = i => (n - data.length + i) * width / (n - 1);
            const y = v => height - 2 - (v / peak) * (height - 4);

            ctx.beginPath();
            ctx.moveTo(x(0), height);
            data.forEach((d, i) => ctx.lineTo(x(i), y(d.down)));
            ctx.lineTo(x(data.length - 1), height);
            ctx.closePath();
            ctx.fillStyle = Qt.alpha(downColor, 0.25);
            ctx.fill();

            ctx.lineWidth = 1.5;
            ctx.strokeStyle = downColor;
            ctx.beginPath();
            data.forEach((d, i) => i === 0 ? ctx.moveTo(x(i), y(d.down)) : ctx.lineTo(x(i), y(d.down)));
            ctx.stroke();

            ctx.strokeStyle = upColor;
            ctx.beginPath();
            data.forEach((d, i) => i === 0 ? ctx.moveTo(x(i), y(d.up)) : ctx.lineTo(x(i), y(d.up)));
            ctx.stroke();
        }

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            radius: Theme.radius.sm
            border.width: 1
            border.color: Qt.alpha(Theme.colors.outline, 0.3)
        }
    }

    // Details
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Theme.spacing.md
        rowSpacing: Theme.spacing.xs

        Repeater {
            model: [
                [I18n.t("Interface"), Network.interfaceName],
                [I18n.t("Endereço IP"), Network.ipAddress],
                [I18n.t("Velocidade do link"), Network.isWired && Network.device?.linkSpeed > 0 ? `${Network.device.linkSpeed} Mb/s` : ""],
                [I18n.t("Internet"), !Network.connected ? I18n.t("sem conexão") : Network.limited ? I18n.t("limitada") : I18n.t("ok")]
            ].filter(pair => pair[1] !== "")
             .reduce((all, pair) => all.concat(pair), [])   // [[a, b], [c, d]] → [a, b, c, d] (no .flat() in QML's JS)

            BarText {
                required property string modelData
                required property int index
                Layout.fillWidth: index % 2 === 0
                horizontalAlignment: index % 2 === 0 ? Text.AlignLeft : Text.AlignRight
                text: modelData
                bold: index % 2 === 1
                font.pixelSize: Theme.font.size.small
                color: index % 2 === 0 ? Theme.colors.surfaceVariantText : Theme.colors.surfaceText
            }
        }
    }
}
