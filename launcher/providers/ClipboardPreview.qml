import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// Prévia de um item do clipboard: o texto completo ou a imagem.
// A lista só tem os primeiros 100 caracteres; aqui pedimos o conteúdo inteiro
// ao cliphist, sob demanda (só do item selecionado).
Item {
    id: root

    property var entry // item selecionado (vem do launcher)

    readonly property var current: entry?.clip ?? null
    property string fullText: ""
    property string imagePath: ""

    onCurrentChanged: load()
    Component.onCompleted: load()

    // "1 linha" / "3 linhas" (singular e plural certinhos)
    function stats(text: string): string {
        const chars = text.length;
        const lines = text ? text.split("\n").length : 0;
        return `${chars} ${chars === 1 ? "caractere" : "caracteres"} · ${lines} ${lines === 1 ? "linha" : "linhas"}`;
    }

    function load() {
        fullText = "";
        imagePath = "";
        decoder.running = false;
        if (!current) return;

        if (current.isImage) {
            // Decodifica pra um arquivo no cache (uma vez só por item) e mostra
            const ext = current.info.split(" ").find(w => /^(png|jpe?g|gif|webp|bmp)$/.test(w)) ?? "png";
            decoder.command = ["sh", "-c",
                'mkdir -p "$1" && f="$1/$2.$3" && { [ -s "$f" ] || cliphist decode "$2" > "$f"; } && printf "%s" "$f"',
                "sh", Quickshell.cachePath("clipboard"), current.id, ext];
        } else {
            // Texto: no máximo 20 mil caracteres (não precisa mais que isso pra prévia)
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

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacing.sm

        // ===== Imagem =====
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.current?.isImage ?? false

            Image {
                anchors.centerIn: parent
                source: root.imagePath
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                // sourceSize (sem definir) = tamanho original do arquivo.
                // Nunca maior que isso: imagem pequena aparece no tamanho real, sem borrar;
                // imagem grande é reduzida pra caber (o fillMode mantém a proporção).
                width: Math.min(parent.width, sourceSize.width)
                height: Math.min(parent.height, sourceSize.height)
            }
        }

        // ===== Texto (rola se for grande) =====
        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !(root.current?.isImage ?? true)
            clip: true
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            BarText {
                id: body
                width: parent.width
                text: root.fullText
                bold: false
                textFormat: Text.PlainText // texto copiado nunca é interpretado como HTML
                wrapMode: Text.WrapAnywhere
                font.family: Theme.font.mono
                color: Theme.colors.surfaceText
            }
        }

        // ===== Rodapé =====
        BarText {
            Layout.fillWidth: true
            visible: root.current !== null
            text: root.current?.isImage
                ? root.current.info
                : root.stats(root.fullText)
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
    }
}
