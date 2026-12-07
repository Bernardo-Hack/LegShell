import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.config
import qs.services

Item {
    id: root

    property var entry

    readonly property var current: entry?.clip ?? null
    property string fullText: ""
    property string imagePath: ""

    readonly property string currentKey: entry ? `${entry.key}|${current?.text ?? ""}` : ""
    onCurrentKeyChanged: load()
    Component.onCompleted: load()

    function stats(text: string): string {
        const chars = text.length;
        const lines = text ? text.split("\n").length : 0;
        return I18n.t(chars === 1 ? "%1 caractere" : "%1 caracteres", chars) + " · "
            + I18n.t(lines === 1 ? "%1 linha" : "%1 linhas", lines);
    }

    function load() {
        fullText = "";
        imagePath = "";
        decoder.running = false;
        if (!current) return;

        if (current.file) {
            if (current.isImage) {
                imagePath = "file://" + current.file;
                return;
            }
            decoder.command = ["head", "-c", "20000", current.file];
            decoder.running = true;
            return;
        }

        if (current.isImage) {
            const ext = current.info.split(" ").find(w => /^(png|jpe?g|gif|webp|bmp)$/.test(w)) ?? "png";
            decoder.command = ["sh", "-c",
                'mkdir -p "$1" && f="$1/$2.$3" && { [ -s "$f" ] || cliphist decode "$2" > "$f"; } && printf "%s" "$f"',
                "sh", Quickshell.cachePath("clipboard"), current.id, ext];
        } else {
            decoder.command = ["sh", "-c", 'cliphist decode "$1" | head -c 20000', "sh", current.id];
        }
        decoder.running = true;
    }

    Process {
        id: decoder
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.current?.isImage) root.imagePath = "file://" + text;
                else root.fullText = text;
            }
        }
    }

    implicitHeight: content.implicitHeight

    ColumnLayout {
        id: content
        anchors.fill: parent
        spacing: Theme.spacing.sm

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: visible ? clipImage.implicitHeight : 0
            visible: root.current?.isImage ?? false

            Image {
                id: clipImage
                anchors.centerIn: parent
                source: root.imagePath
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                sourceSize: Qt.size(1200, 900)
                width: Math.min(parent.width, implicitWidth)
                height: Math.min(parent.height, implicitHeight)
            }
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: visible ? body.implicitHeight : 0
            visible: !(root.current?.isImage ?? true)
            clip: true
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            BarText {
                id: body
                width: parent.width
                text: root.fullText
                bold: false
                textFormat: Text.PlainText
                wrapMode: Text.WrapAnywhere
                font.family: Theme.font.mono
                color: Theme.colors.surfaceText
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            spacing: Theme.spacing.sm

            BarText {
                Layout.fillWidth: true
                visible: root.current !== null
                text: root.current?.isImage
                    ? root.current.info
                    : root.stats(root.fullText)
                bold: false
                elide: Text.ElideRight
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.outline
            }

            PillButton {
                readonly property bool pinned: (root.entry?.pin ?? null) !== null
                visible: root.current !== null && (pinned || !Clipboard.isPinned(root.current))
                text: pinned ? I18n.t("Desafixar") : I18n.t("Fixar")
                accent: Theme.colors.primary
                onClicked: {
                    if (pinned) Clipboard.unpin(root.entry.pin.id);
                    else Clipboard.pin(root.current);
                }
            }

            PillButton {
                id: clearButton
                property bool armed: false
                visible: Clipboard.entries.length > 0
                text: armed ? I18n.t("Clique de novo para apagar tudo") : I18n.t("Limpar histórico")
                accent: Theme.colors.error
                onClicked: {
                    if (armed) {
                        armed = false;
                        Clipboard.clear();
                    } else {
                        armed = true;
                        disarm.restart();
                    }
                }
                Timer {
                    id: disarm
                    interval: 3000
                    onTriggered: clearButton.armed = false
                }
            }
        }
    }
}
