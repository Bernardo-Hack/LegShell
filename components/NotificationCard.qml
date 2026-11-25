import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.services

// Cartão de uma notificação. Usado nos popups e no histórico.
//   popup: true  → some sozinho depois do tempo (pausa com o mouse em cima)
//   popup: false → fica até ser dispensado (histórico)
Rectangle {
    id: root

    required property Notification notification
    property bool popup: false

    readonly property bool critical: notification.urgency === NotificationUrgency.Critical
    readonly property int timeout: popup ? Notifications.timeoutFor(notification) : 0
    property real elapsed: 0
    property bool closing: false

    readonly property string iconSource: Notifications.iconFor(notification)

    // Ações que viram botões ("default" é o clique no cartão, não vira botão)
    readonly property var buttons: notification.actions.filter(a => a.identifier !== "default")
    readonly property var defaultAction: notification.actions.find(a => a.identifier === "default") ?? null

    implicitWidth: 360
    implicitHeight: content.implicitHeight + Theme.spacing.lg * 2
    radius: Theme.radius.lg
    color: Theme.colors.surface
    border.width: 1
    border.color: critical ? Theme.colors.error : Qt.alpha(Theme.colors.outline, 0.5)
    clip: true

    // ===== Entrada e saída =====
    // "transform" move o desenho sem brigar com o layout (que controla o x de verdade).
    transform: Translate { id: shift }

    Component.onCompleted: if (popup) enterAnim.start()

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: shift; property: "x"; from: -root.width - 24; to: 0; duration: Theme.anim.slow; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "opacity"; from: 0; to: 1; duration: Theme.anim.slow }
    }

    // dismiss = true  → apaga de vez (some do histórico também)
    // dismiss = false → só esconde o popup (continua no histórico)
    function close(dismiss: bool) {
        if (closing) return;
        closing = true;
        exitAnim.dismiss = dismiss;
        exitAnim.start();
    }

    ParallelAnimation {
        id: exitAnim
        property bool dismiss: false

        NumberAnimation { target: shift; property: "x"; to: root.popup ? -root.width - 24 : 0; duration: Theme.anim.normal; easing.type: Easing.InCubic }
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: Theme.anim.normal }

        onFinished: {
            if (dismiss) root.notification.dismiss();
            else Notifications.hidePopup(root.notification.id);
        }
    }

    // ===== Tempo de vida do popup =====
    HoverHandler { id: hover }

    Timer {
        interval: 50
        repeat: true
        running: root.popup && root.timeout > 0 && !hover.hovered && !root.closing
        onTriggered: {
            root.elapsed += interval;
            if (root.elapsed >= root.timeout) root.close(false);
        }
    }

    // Clique no cartão = ação padrão do app (ex.: abrir a conversa)
    MouseArea {
        anchors.fill: parent
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.defaultAction) {
                root.defaultAction.invoke();
                root.close(true);
            }
        }
    }

    // ===== Conteúdo =====
    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.lg }
        spacing: Theme.spacing.md

        // Ícone (ou um sino, se o app não mandou nenhum)
        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 40
            implicitHeight: 40
            radius: Theme.radius.md
            color: Theme.colors.surfaceVariant

            IconImage {
                anchors.centerIn: parent
                visible: root.iconSource !== ""
                source: root.iconSource
                implicitSize: 28
            }
            Icon {
                anchors.centerIn: parent
                visible: root.iconSource === ""
                name: "bell"
                size: 20
                color: Theme.colors.primary
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.xs

            // App + horário + fechar
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                BarText {
                    Layout.fillWidth: true
                    text: root.notification.appName || "Notificação"
                    bold: false
                    elide: Text.ElideRight
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.surfaceVariantText
                }
                BarText {
                    // Time.date muda a cada segundo → o "há X min" se atualiza sozinho
                    text: Notifications.ago(root.notification.id, Time.date)
                    bold: false
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }
                IconButton {
                    icon: "x"
                    iconSize: 14
                    implicitWidth: 20
                    implicitHeight: 20
                    onClicked: root.close(true)
                }
            }

            BarText {
                Layout.fillWidth: true
                text: root.notification.summary
                elide: Text.ElideRight
                color: root.critical ? Theme.colors.error : Theme.colors.surfaceText
            }

            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.notification.body
                bold: false
                textFormat: Text.StyledText // aceita <b>, <i>, <a>... que alguns apps mandam
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                color: Theme.colors.surfaceVariantText
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            // Botões de ação (ex.: "Responder", "Marcar como lida")
            RowLayout {
                Layout.topMargin: Theme.spacing.sm
                visible: root.buttons.length > 0
                spacing: Theme.spacing.sm

                Repeater {
                    model: root.buttons

                    delegate: Rectangle {
                        required property NotificationAction modelData

                        implicitWidth: label.implicitWidth + Theme.spacing.lg * 2
                        implicitHeight: 26
                        radius: height / 2
                        color: actionMouse.containsMouse ? Theme.colors.hover : Theme.colors.surfaceVariant
                        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

                        BarText {
                            id: label
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            font.pixelSize: Theme.font.size.small
                            color: actionMouse.containsMouse ? Theme.colors.hoverText : Theme.colors.surfaceText
                        }

                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                parent.modelData.invoke();
                                root.close(true);
                            }
                        }
                    }
                }
            }
        }
    }

    // Barrinha do tempo restante (só popup com tempo)
    Rectangle {
        visible: root.popup && root.timeout > 0
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: root.radius; bottomMargin: 2 }
        height: 2
        radius: 1
        color: Qt.alpha(Theme.colors.primary, 0.7)
        width: (parent.width - root.radius * 2) * Math.max(0, 1 - root.elapsed / Math.max(1, root.timeout))
    }
}
