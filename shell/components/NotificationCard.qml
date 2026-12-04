import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.services
import qs.config

// Card for one notification. Used in the popups and in the history.
//   popup: true  → disappears on its own after the timeout (pauses on hover)
//   popup: false → stays until dismissed (history)
Rectangle {
    id: root

    required property Notification notification
    property bool popup: false
    // Popup: the side it slides in from / out to: "left" | "right" | "top" | "bottom"
    property string slideFrom: "left"

    readonly property bool critical: notification.urgency === NotificationUrgency.Critical
    readonly property int timeout: popup ? Notifications.timeoutFor(notification) : 0
    property real elapsed: 0
    property bool closing: false

    readonly property string iconSource: Notifications.iconFor(notification)

    // Actions that become buttons ("default" is the click on the card, not a button)
    readonly property var buttons: notification.actions.filter(a => a.identifier !== "default")
    readonly property var defaultAction: notification.actions.find(a => a.identifier === "default") ?? null

    implicitWidth: 360
    implicitHeight: content.implicitHeight + Theme.spacing.lg * 2
    radius: Theme.radius.lg
    color: Theme.colors.panel
    border.width: 1
    border.color: critical ? Theme.colors.error : Qt.alpha(Theme.colors.outline, 0.5)
    clip: true

    // ===== Enter and exit =====
    // "transform" moves the drawing without fighting the layout (which owns the real x).
    transform: Translate { id: shift }
    readonly property bool slidesSideways: slideFrom === "left" || slideFrom === "right"
    // Just past the card's own size, on the slideFrom side
    readonly property real slideOffset: (slideFrom === "left" || slideFrom === "top" ? -1 : 1)
        * ((slidesSideways ? width : height) + 24)

    Component.onCompleted: if (popup) enterAnim.start()

    ParallelAnimation {
        id: enterAnim
        Anim { target: shift; property: root.slidesSideways ? "x" : "y"; from: root.slideOffset; to: 0; duration: Theme.anim.slow }
        Anim { target: root; property: "opacity"; from: 0; to: 1; duration: Theme.anim.slow }
    }

    // dismiss = true  → deletes it for good (also removed from the history)
    // dismiss = false → only hides the popup (stays in the history)
    // Exit like the launcher's: the LAST popup on screen just goes away, so its
    // window closes and Hyprland's layer animation fades it out (blur included).
    // With others still showing, the window stays: this card fades out by itself,
    // with Hyprland's timing and curve (Theme.anim.exit).
    function close(dismiss: bool) {
        if (closing) return;
        closing = true;
        exitAnim.dismiss = dismiss;
        if (popup && Notifications.popups.length <= 1) exitAnim.finish();
        else exitAnim.start();
    }

    ParallelAnimation {
        id: exitAnim
        property bool dismiss: false

        Anim { target: root; property: "opacity"; to: 0; duration: root.popup ? Theme.anim.exit : Theme.anim.normal }

        onFinished: finish()
        function finish() {
            if (dismiss) root.notification.dismiss();
            else Notifications.hidePopup(root.notification.id);
        }
    }

    // ===== Popup lifetime =====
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

    // Click on the card = the app's default action (e.g. open the conversation)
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

    // ===== Content =====
    RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.lg }
        spacing: Theme.spacing.md

        // Icon (or a bell, if the app didn't send one)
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

            // App + time + close
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing.sm

                BarText {
                    Layout.fillWidth: true
                    text: root.notification.appName || I18n.t("Notificação")
                    bold: false
                    elide: Text.ElideRight
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.surfaceVariantText
                }
                BarText {
                    // Time.minute changes every minute → "X min ago" updates by itself
                    text: Notifications.ago(root.notification.id, Time.minute)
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
                textFormat: Text.StyledText // accepts <b>, <i>, <a>... that some apps send
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
                color: Theme.colors.surfaceVariantText
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            // Action buttons (e.g. "Reply", "Mark as read")
            RowLayout {
                Layout.topMargin: Theme.spacing.sm
                visible: root.buttons.length > 0
                spacing: Theme.spacing.sm

                Repeater {
                    model: root.buttons

                    delegate: Rectangle {
                        required property NotificationAction modelData

                        implicitWidth: label.implicitWidth + Theme.spacing.lg * 2
                        implicitHeight: Theme.font.size.small + 16
                        radius: Theme.radius.pill(height)
                        color: actionMouse.containsMouse ? Theme.colors.hover : Theme.colors.surfaceVariant
                        Behavior on color { ColorAnim { duration: Theme.anim.fast } }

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

    // Remaining-time bar (only popups with a timeout)
    Rectangle {
        visible: root.popup && root.timeout > 0
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: root.radius; bottomMargin: 2 }
        height: 2
        radius: 1
        color: Qt.alpha(Theme.colors.primary, 0.7)
        width: (parent.width - root.radius * 2) * Math.max(0, 1 - root.elapsed / Math.max(1, root.timeout))
    }
}
