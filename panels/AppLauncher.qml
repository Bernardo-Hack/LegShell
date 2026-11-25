import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Launcher estilo Spotlight.
//   digitar = busca em todas as seções     Super+1 = All   Super+2/3/4... = só uma seção
//   ←/→ = troca de seção   ↑/↓ = navega   Enter = ação   Shift+Enter = ação alternativa   Shift+Delete = apagar
//   Esc = limpa a busca (ou fecha, se já estiver vazia)
Scope {
    // qs ipc call launcher toggle | open | close | clipboard
    IpcHandler {
        target: "launcher"

        function toggle(): void { Launcher.toggle(); }
        function open(): void { Launcher.show(0); }
        function close(): void { Launcher.close(); }
        function clipboard(): void { Launcher.showSection("clipboard"); }
        // Genérico: qs ipc call launcher section apps
        function section(key: string): void { Launcher.showSection(key); }
    }

    LazyLoader {
        active: Launcher.open

        PanelWindow {
            id: window

            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-launcher"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            readonly property int rowHeight: 44
            readonly property int headerHeight: 28

            // Recalcula a cada letra, a cada troca de filtro, e quando os dados
            // das seções mudam (ex.: uma cópia nova no clipboard).
            readonly property var results: Launcher.results(search.text)
            readonly property var current: results[list.currentIndex] ?? null
            // Sem item selecionado (lista vazia) mas com uma seção filtrada: a prévia
            // continua sendo a daquela seção (ex.: "Nenhuma notificação" + Não perturbe).
            readonly property var currentProvider: current
                ? Launcher.providers[current.providerIndex]
                : (Launcher.filter > 0 ? Launcher.providers[Launcher.filter - 1] : null)

            // ===== Navegação (pulando os cabeçalhos) =====
            function firstSelectable(): int {
                return results.findIndex(r => !r.header);
            }

            function move(step: int) {
                const n = results.length;
                if (n === 0) return;
                let i = list.currentIndex;
                for (let tries = 0; tries < n; tries++) {
                    i = (i + step + n) % n;
                    if (!results[i].header) {
                        list.currentIndex = i;
                        return;
                    }
                }
            }

            // Lista mudou (digitou, trocou filtro): seleção volta pro primeiro item.
            onResultsChanged: list.currentIndex = firstSelectable()

            // ===== Fundo: clicar fora fecha =====
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha("black", 0.3)
                opacity: 0
                NumberAnimation on opacity { to: 1; duration: Theme.anim.normal }

                MouseArea {
                    anchors.fill: parent
                    onClicked: Launcher.close()
                }
            }

            // ===== Painel =====
            Rectangle {
                id: panel

                // A BORDA DE BAIXO fica fixa (é onde está a busca); o painel tem
                // altura fixa, então nada pula de lugar enquanto você digita.
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                // y: parent.height * 0.66 - height
                width: 850
                height: 550
                radius: Theme.radius.lg
                color: Theme.colors.surface
                border.width: 1
                border.color: Qt.alpha(Theme.colors.outline, 0.5)
                clip: true

                opacity: 0
                scale: 0.97
                ParallelAnimation {
                    running: true
                    NumberAnimation { target: panel; property: "opacity"; to: 1; duration: Theme.anim.normal }
                    NumberAnimation { target: panel; property: "scale"; to: 1; duration: Theme.anim.normal; easing.type: Easing.OutCubic }
                }

                MouseArea { anchors.fill: parent } // clique dentro não fecha

                ColumnLayout {
                    anchors { fill: parent; margins: Theme.spacing.md }
                    spacing: Theme.spacing.sm

                    // ===== Resultados + prévia =====
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.spacing.md

                        // Lista de items
                        ListView {
                            id: list

                            Layout.preferredWidth: 400
                            Layout.fillHeight: true
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            // objectProp "key": o ScriptModel reconhece "o mesmo item"
                            // entre uma busca e outra pela chave (e não recria à toa).
                            model: ScriptModel {
                                values: window.results
                                objectProp: "key"
                            }

                            highlight: Rectangle {
                                radius: Theme.radius.md
                                color: Theme.colors.surfaceVariant
                                border.width: 1
                                border.color: Qt.alpha(Theme.colors.primary, 0.5)
                            }
                            highlightMoveDuration: Theme.anim.fast
                            highlightResizeDuration: 0

                            delegate: Item {
                                id: row

                                required property var modelData
                                required property int index

                                readonly property bool isHeader: modelData.header
                                readonly property string iconSource: modelData.iconSource ?? ""

                                width: ListView.view.width
                                height: isHeader ? window.headerHeight : window.rowHeight

                                // --- Cabeçalho de seção ---
                                RowLayout {
                                    visible: row.isHeader
                                    anchors { fill: parent; leftMargin: Theme.spacing.sm; topMargin: Theme.spacing.sm }
                                    spacing: Theme.spacing.sm

                                    Icon {
                                        name: row.modelData.icon ?? ""
                                        size: 12
                                        color: Theme.colors.outline
                                    }
                                    BarText {
                                        Layout.fillWidth: true
                                        text: (row.modelData.title ?? "").toUpperCase()
                                        font.pixelSize: Theme.font.size.small
                                        font.letterSpacing: 1
                                        color: Theme.colors.outline
                                    }
                                }

                                // --- Item ---
                                RowLayout {
                                    visible: !row.isHeader
                                    anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
                                    spacing: Theme.spacing.md

                                    Item {
                                        implicitWidth: 28
                                        implicitHeight: 28

                                        IconImage {
                                            anchors.fill: parent
                                            visible: row.iconSource !== ""
                                            source: row.iconSource
                                        }
                                        Icon {
                                            anchors.centerIn: parent
                                            visible: row.iconSource === ""
                                            name: row.modelData.icon ?? ""
                                            size: 20
                                            color: Theme.colors.primary
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        BarText {
                                            Layout.fillWidth: true
                                            text: row.modelData.title ?? ""
                                            textFormat: Text.PlainText
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                        }
                                        BarText {
                                            Layout.fillWidth: true
                                            visible: text !== ""
                                            text: row.modelData.subtitle ?? ""
                                            bold: false
                                            elide: Text.ElideRight
                                            font.pixelSize: Theme.font.size.small
                                            color: Theme.colors.surfaceVariantText
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !row.isHeader
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    // Só segue o mouse quando ele SE MEXE (ver lição do launcher)
                                    onPositionChanged: list.currentIndex = row.index
                                    onClicked: mouse => Launcher.activate(row.modelData, mouse.modifiers & Qt.ShiftModifier)
                                }
                            }

                            // Nada encontrado
                            BarText {
                                anchors.centerIn: parent
                                visible: list.count === 0
                                text: "Nada encontrado"
                                bold: false
                                color: Theme.colors.outline
                            }
                        }

                        // Separador
                        Rectangle {
                            Layout.fillHeight: true
                            implicitWidth: 1
                            color: Qt.alpha(Theme.colors.outline, 0.3)
                        }

                        // Prévia: o provedor do item selecionado decide o que mostrar
                        Loader {
                            id: preview
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.margins: Theme.spacing.sm
                            sourceComponent: window.currentProvider?.preview ?? null
                        }

                        // O Loader cria o componente; o Binding entrega o item atual pra ele.
                        Binding {
                            target: preview.item
                            property: "entry"
                            value: window.current
                            when: preview.item !== null
                        }
                    }

                    // ===== Separador entre as listas e a parte de baixo =====
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Qt.alpha(Theme.colors.outline, 0.3) // mesma cor do separador vertical
                    }

                    // ===== Abas + dicas =====
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.sm

                        Repeater {
                            // [Tudo, Apps, Clipboard, ...]
                            model: [{ name: "All", icon: "search" }]
                                .concat(Launcher.providers.map(p => ({ name: p.name, icon: p.icon })))

                            delegate: Rectangle {
                                id: tab

                                required property var modelData
                                required property int index

                                readonly property bool active: Launcher.filter === index

                                implicitWidth: tabRow.implicitWidth + Theme.spacing.md * 2
                                implicitHeight: 26
                                radius: height / 2
                                color: active ? Qt.alpha(Theme.colors.primary, 0.2)
                                     : tabMouse.containsMouse ? Theme.colors.surfaceVariant
                                     : Qt.alpha(Theme.colors.surfaceVariant, 0)
                                Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

                                RowLayout {
                                    id: tabRow
                                    anchors.centerIn: parent
                                    spacing: Theme.spacing.xs

                                    Icon {
                                        name: tab.modelData.icon
                                        size: 12
                                        color: tab.active ? Theme.colors.primary : Theme.colors.surfaceVariantText
                                    }
                                    BarText {
                                        text: tab.modelData.name
                                        font.pixelSize: Theme.font.size.small
                                        color: tab.active ? Theme.colors.primary : Theme.colors.surfaceVariantText
                                    }
                                    BarText {
                                        text: `|${tab.index + 1}` // abas numeradas a partir de 1
                                        bold: false
                                        font.pixelSize: Theme.font.size.small
                                        color: Theme.colors.outline
                                    }
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Launcher.filter = tab.index
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        BarText {
                            text: "←→ sections   " + (window.currentProvider?.hint ?? "") + "   esc exit"
                            bold: false
                            font.pixelSize: Theme.font.size.small
                            color: Theme.colors.outline
                        }
                    }

                    // ===== Busca (embaixo) =====
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 44
                        radius: Theme.radius.md
                        color: Theme.colors.surfaceVariant

                        RowLayout {
                            anchors { fill: parent; leftMargin: Theme.spacing.lg; rightMargin: Theme.spacing.lg }
                            spacing: Theme.spacing.md

                            Icon {
                                name: Launcher.filter === 0 ? "search" : Launcher.providers[Launcher.filter - 1].icon
                                color: Theme.colors.primary
                            }

                            TextInput {
                                id: search
                                Layout.fillWidth: true
                                focus: true
                                color: Theme.colors.surfaceText
                                selectionColor: Qt.alpha(Theme.colors.primary, 0.4)
                                font.family: Theme.font.family
                                font.pixelSize: Theme.font.size.large
                                clip: true

                                BarText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: search.text === ""
                                    text: Launcher.filter === 0
                                        ? "Buscar…"
                                        : `Buscar em ${Launcher.providers[Launcher.filter - 1].name}…`
                                    bold: false
                                    font.pixelSize: Theme.font.size.large
                                    color: Theme.colors.outline
                                }

                                Keys.onPressed: event => {
                                    const ctrl = event.modifiers & Qt.ControlModifier;
                                    const shift = event.modifiers & Qt.ShiftModifier;
                                    const meta = event.modifiers & Qt.MetaModifier; // Super

                                    if (meta && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                                        Launcher.selectTab(event.key - Qt.Key_0);
                                    } else if (event.key === Qt.Key_Escape) {
                                        if (search.text !== "") search.text = "";
                                        else Launcher.close();
                                    } else if (!shift && !ctrl && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                                        // ←/→ trocam de seção (o cursor do texto ainda anda com Home/End e mouse)
                                        Launcher.cycleFilter(event.key === Qt.Key_Right ? 1 : -1);
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        Launcher.activate(window.current, shift);
                                    } else if (shift && event.key === Qt.Key_Delete) {
                                        Launcher.remove(window.current);
                                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || (ctrl && event.key === Qt.Key_J)) {
                                        window.move(1);
                                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (ctrl && event.key === Qt.Key_K)) {
                                        window.move(-1);
                                    } else {
                                        return; // tecla normal: o TextInput escreve
                                    }
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
