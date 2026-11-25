import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components

// Ícone do app + título da janela focada.
// Título comprido é cortado com "…" e rola quando passa o mouse.
RowLayout {
    id: root

    property int maxWidth: 300

    // Janela focada (null se não tiver nenhuma).
    // Usa o protocolo Wayland de toplevels em vez do Hyprland.activeToplevel,
    // porque esse último só é preenchido no PRIMEIRO evento de foco, e depois
    // de cada reload a barra ficaria vazia até você trocar de janela.
    readonly property Toplevel toplevel: ToplevelManager.activeToplevel

    // "?." e "??": se algo no caminho for null, cai no valor padrão em vez de dar erro.
    readonly property string title: toplevel?.title ?? ""
    readonly property string appId: toplevel?.appId ?? ""

    // appId ("firefox", "kitty"...) → arquivo .desktop → nome do ícone → caminho da imagem.
    readonly property DesktopEntry entry: appId ? DesktopEntries.heuristicLookup(appId) : null
    readonly property string iconSource: Quickshell.iconPath(entry?.icon ?? appId, true)

    // Some da barra quando não tem janela (e o layout fecha o espaço).
    visible: title !== ""
    spacing: Theme.spacing.sm

    IconImage {
        source: root.iconSource
        visible: root.iconSource !== ""
        implicitSize: 16
    }

    // "Janela" que recorta o título (clip) quando ele é maior que maxWidth.
    Item {
        id: titleBox

        readonly property real overflow: titleText.implicitWidth - width

        clip: true
        implicitHeight: titleText.implicitHeight
        Layout.preferredWidth: Math.min(titleText.implicitWidth, root.maxWidth)

        BarText {
            id: titleText
            text: root.title
            bold: false

            // Sem hover: largura da caixa + "…".  Com hover: largura total, pra poder rolar.
            width: hover.hovered ? implicitWidth : titleBox.width
            elide: Text.ElideRight
        }

        HoverHandler {
            id: hover
            cursorShape: titleBox.overflow > 0 ? Qt.SizeHorCursor : Qt.ArrowCursor
        }

        // Letreiro: espera → rola até o fim → espera → volta. Repete enquanto tiver hover.
        SequentialAnimation {
            running: hover.hovered && titleBox.overflow > 0
            loops: Animation.Infinite

            PauseAnimation { duration: 500 }
            NumberAnimation {
                target: titleText; property: "x"
                to: -titleBox.overflow
                duration: Math.max(0, titleBox.overflow) * 20 // ~50px por segundo (nunca negativo)
            }
            PauseAnimation { duration: 1000 }
            NumberAnimation {
                target: titleText; property: "x"
                to: 0
                duration: Theme.anim.slow
                easing.type: Easing.OutCubic
            }

            // Saiu o mouse no meio da rolagem: volta o texto pro começo.
            onRunningChanged: if (!running) titleText.x = 0
        }
    }
}
