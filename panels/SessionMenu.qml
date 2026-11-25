import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

// Menu de sessão: tela escurecida + painel central com as ações.
//   1-5 = escolhe   ←/→ = navega   Enter = confirma   Esc = cancela/fecha
//   Ações com contagem: apertar de novo (ou Esc) cancela.
Scope {
    id: root

    // Permite abrir/fechar de fora:  qs ipc call session toggle
    // (é assim que um atalho do Hyprland vai abrir o menu, na Fase 5)
    IpcHandler {
        target: "session"

        function toggle(): void { Session.toggleMenu(); }
        function open(): void { Session.openMenu(); }
        function close(): void { Session.closeMenu(); }
    }

    // LazyLoader: a janela só EXISTE enquanto o menu está aberto.
    // Fechou = destruída (não gasta memória, e o estado zera sozinho).
    LazyLoader {
        active: Session.menuOpen

        PanelWindow {
            id: window

            // Abre no monitor que está com foco.
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

            // Tela inteira, por cima de tudo (inclusive das barras).
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-session"
            // Exclusive = o teclado inteiro vem pra cá enquanto estiver aberto.
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            color: "transparent"

            // ===== Estado =====
            property int selected: 0
            // Ação em contagem, pela POSIÇÃO na lista (-1 = nenhuma).
            // Não dá pra guardar o objeto e comparar com "===": o Repeater entrega
            // uma CÓPIA de cada item como modelData, então nunca seria "o mesmo".
            property int pendingIndex: -1
            property int remaining: 0     // segundos inteiros, pro texto "Em 3…"
            property real progress: 1     // 1 → 0, contínuo, pra barrinha

            function choose(index: int) {
                const action = Session.actions[index];
                selected = index;
                if (pendingIndex === index) {
                    cancel(); // mesma ação de novo = desiste
                } else if (action.countdown > 0) {
                    pendingIndex = index;
                    remaining = action.countdown;
                    countdown.restart();
                    progressAnim.duration = action.countdown * 1000;
                    progressAnim.restart();
                } else {
                    Session.run(action);
                }
            }

            function cancel() {
                countdown.stop();
                progressAnim.stop();
                pendingIndex = -1;
            }

            // Texto: tica de 1 em 1 segundo e executa no fim.
            Timer {
                id: countdown
                interval: 1000
                repeat: true
                onTriggered: {
                    window.remaining--;
                    if (window.remaining <= 0) {
                        stop();
                        Session.run(Session.actions[window.pendingIndex]);
                    }
                }
            }

            // Barrinha: anima "progress" de 1 a 0 suavemente durante a contagem inteira.
            NumberAnimation {
                id: progressAnim
                target: window
                property: "progress"
                from: 1
                to: 0
            }

            // Dimmed Background
            Rectangle {
                id: backdrop
                anchors.fill: parent
                color: Qt.alpha("black", 0.45)
                opacity: 0
                NumberAnimation on opacity { to: 1; duration: Theme.anim.normal }

                MouseArea {
                    anchors.fill: parent
                    onClicked: Session.closeMenu()
                }
            }

            // Keyboard inputs
            Item {
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    const n = Session.actions.length;
                    if (event.key === Qt.Key_Escape) {
                        if (window.pendingIndex >= 0) window.cancel();
                        else Session.closeMenu();
                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                        window.selected = (window.selected - 1 + n) % n;
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L || event.key === Qt.Key_Tab) {
                        window.selected = (window.selected + 1) % n;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        window.choose(window.selected);
                    } else if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + n) {
                        window.choose(event.key - Qt.Key_1);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }

            // Panel
            Rectangle {
                id: panel
                anchors.centerIn: parent

                implicitWidth: buttons.implicitWidth + Theme.spacing.xl * 2
                implicitHeight: buttons.implicitHeight + Theme.spacing.xl * 2
                radius: Theme.radius.lg
                color: Theme.colors.surface
                border.width: 1
                border.color: Qt.alpha(Theme.colors.outline, 0.5)

                // Entrada: aparece crescendo um pouquinho
                opacity: 0
                scale: 0.90
                ParallelAnimation {
                    running: true
                    NumberAnimation { target: panel; property: "opacity"; to: 1; duration: Theme.anim.normal }
                    NumberAnimation { target: panel; property: "scale"; to: 1; duration: Theme.anim.normal; easing.type: Easing.OutCubic }
                }

                // Clique DENTRO do painel não pode fechar o menu (o backdrop está por baixo).
                MouseArea { anchors.fill: parent }

                // Destaque da seleção: UM retângulo só, que desliza até o botão
                // selecionado. Fica declarado antes dos botões = desenhado por baixo deles.
                Rectangle {
                    id: highlight

                    // O botão selecionado. "count" no binding faz recalcular quando
                    // o Repeater termina de criar os botões.
                    readonly property Item target: repeater.count > 0 ? repeater.itemAt(window.selected) : null
                    readonly property bool destructive: Session.actions[window.selected]?.destructive ?? false

                    visible: target !== null
                    x: buttons.x + (target?.x ?? 0)
                    y: buttons.y + (target?.y ?? 0)
                    width: target?.width ?? 0
                    height: target?.height ?? 0

                    radius: Theme.radius.md
                    color: Theme.colors.surfaceVariant
                    border.width: 1
                    border.color: Qt.alpha(destructive ? Theme.colors.error : Theme.colors.primary, 0.6)

                    // Só anima depois da entrada do painel: senão, ao abrir, o destaque
                    // viria deslizando lá da esquerda (x = 0) até o primeiro botão.
                    Behavior on x {
                        enabled: panel.opacity >= 1
                        NumberAnimation { duration: Theme.anim.normal; easing.type: Easing.OutCubic }
                    }
                    Behavior on border.color { ColorAnimation { duration: Theme.anim.normal } }
                }

                RowLayout {
                    id: buttons
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md

                    Repeater {
                        id: repeater
                        model: Session.actions

                        delegate: ActionButton {}
                    }
                }
            }

            // Action Button
            component ActionButton: Rectangle {
                id: button

                required property var modelData
                required property int index

                readonly property bool isPending: window.pendingIndex === index
                readonly property color accent: modelData.destructive ? Theme.colors.error : Theme.colors.primary

                implicitWidth: 104
                implicitHeight: 104
                radius: Theme.radius.md
                // A seleção é desenhada pelo "highlight" lá em cima; aqui só o tom da contagem.
                color: isPending ? Qt.alpha(accent, 0.18) : Qt.alpha(accent, 0)
                Behavior on color { ColorAnimation { duration: Theme.anim.normal } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md

                    Icon {
                        Layout.alignment: Qt.AlignHCenter
                        name: button.isPending ? "timer" : button.modelData.icon
                        size: 32
                        color: button.accent
                    }

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        text: button.isPending ? `Em ${window.remaining}…` : button.modelData.label
                        color: button.isPending ? button.accent : Theme.colors.surfaceText
                    }
                }

                // Número do atalho no canto
                BarText {
                    anchors { top: parent.top; right: parent.right; margins: Theme.spacing.sm }
                    text: button.index + 1
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }

                // Barra de progresso da contagem (encolhe até sumir)
                Rectangle {
                    visible: button.isPending
                    anchors { bottom: parent.bottom; left: parent.left; margins: Theme.spacing.sm }
                    height: 3
                    radius: 2
                    color: button.accent
                    width: (parent.width - Theme.spacing.sm * 2) * window.progress
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: window.selected = button.index
                    onClicked: window.choose(button.index)
                }
            }
        }
    }
}
