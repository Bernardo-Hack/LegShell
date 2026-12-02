import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.config
import qs.services

// Preview of a clipboard item: the full text or the image.
// The list only has the first 100 characters; here we ask cliphist for the
// full content, on demand (only for the selected item).
Item {
    id: root

    property var entry // selected item (comes from the launcher)

    readonly property var current: entry?.clip ?? null
    property string fullText: ""
    property string imagePath: ""

    // Reloads only when it's ANOTHER item: the launcher recomputes its list
    // (and hands over a fresh copy of the same item) on data changes — for a
    // pinned item that meant reloading, blinking and a new process each time.
    // (+ the preview text: after a wipe, cliphist may reuse an id)
    readonly property string currentKey: entry ? `${entry.key}|${current?.text ?? ""}` : ""
    onCurrentKeyChanged: load()
    Component.onCompleted: load()

    // "1 linha" / "3 linhas" (correct singular and plural)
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

        // A pinned item: its own copy of the content (Clipboard.pins)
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
            // Decode into a file in the cache (only once per item) and show it
            const ext = current.info.split(" ").find(w => /^(png|jpe?g|gif|webp|bmp)$/.test(w)) ?? "png";
            decoder.command = ["sh", "-c",
                'mkdir -p "$1" && f="$1/$2.$3" && { [ -s "$f" ] || cliphist decode "$2" > "$f"; } && printf "%s" "$f"',
                "sh", Quickshell.cachePath("clipboard"), current.id, ext];
        } else {
            // Text: at most 20k characters (a preview doesn't need more than that)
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

    // How tall it wants to be (the launcher grows to fit, up to its maximum)
    implicitHeight: content.implicitHeight

    ColumnLayout {
        id: content
        anchors.fill: parent
        spacing: Theme.spacing.sm

        // ===== Image =====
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
                // Decoded at most 1200×900 (aspect ratio kept): the preview is
                // smaller than that anyway, and a 4K screenshot at full size
                // would take ~33 MB of memory. Smaller images load at their size.
                sourceSize: Qt.size(1200, 900)
                // implicitWidth/Height = the decoded size. Never shown bigger than
                // that: small images show at real size, without blur; big ones are
                // scaled down to fit (fillMode keeps the aspect ratio).
                width: Math.min(parent.width, implicitWidth)
                height: Math.min(parent.height, implicitHeight)
            }
        }

        // ===== Text (scrolls if it's long) =====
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
                textFormat: Text.PlainText // copied text is never interpreted as HTML
                wrapMode: Text.WrapAnywhere
                font.family: Theme.font.mono
                color: Theme.colors.surfaceText
            }
        }

        // ===== Footer: size info + clear the whole history =====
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

            // Pin / unpin (Ctrl+P)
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

            // Two clicks: the first one "arms" it for 3 seconds (it can't be undone)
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
