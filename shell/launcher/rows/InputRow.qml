import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

PageRow {
    id: input
    body: inputBody
    clickable: true
    onActivated: input.edit()

    property bool editing: false
    property string error: ""
    property bool reveal: false
    readonly property bool secret: input.row?.password === true

    function edit() {
        input.provider.focusAt(rowIndex);
        error = "";
        field.text = row?.value ?? "";
        editing = true;
        field.forceActiveFocus();
        field.selectAll();
    }
    function finish() {
        stop();
        Launcher.focusSearch();
    }
    function stop() {
        editing = false;
        reveal = false;
        field.text = Qt.binding(() => input.row?.value ?? "");
    }
    function submit() {
        const problem = input.provider.submitRow(row, field.text.trim());
        if (problem) error = problem;
        else finish();
    }

    ColumnLayout {
        id: inputBody
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            Rectangle {
                visible: !!input.row?.swatch
                implicitWidth: 16
                implicitHeight: 16
                radius: Theme.radius.sm
                color: input.row?.swatch || "transparent"
                border.width: 1
                border.color: Qt.alpha(Theme.colors.outline, 0.6)
            }
            Icon { visible: !input.row?.swatch; name: input.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
            BarText { text: input.row?.title ?? "" }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacing.sm
                implicitHeight: Theme.font.size.normal + 16
                radius: Theme.radius.md
                color: Qt.alpha(Theme.colors.surface, 0.85)
                border.width: 1
                border.color: input.editing ? Theme.colors.primary : Qt.alpha(Theme.colors.outline, 0.5)

                TextInput {
                    id: field
                    anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: input.secret ? eye.width + Theme.spacing.sm : Theme.spacing.md }
                    echoMode: input.secret && !input.reveal ? TextInput.Password : TextInput.Normal
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: Theme.colors.surfaceText
                    selectionColor: Qt.alpha(Theme.colors.primary, 0.4)
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size.normal
                    selectByMouse: true
                    readOnly: !input.editing
                    text: input.row?.value ?? ""
                    onTextEdited: input.error = ""

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: input.row?.placeholder ?? ""
                        bold: false
                        color: Theme.colors.outline
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !input.editing
                        cursorShape: Qt.IBeamCursor
                        onClicked: input.edit()
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) input.submit();
                        else if (event.key === Qt.Key_Tab && input.row?.completes) input.provider.completeRow(input.row, field.text);
                        else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                            input.error = "";
                            input.finish();
                        } else return;
                        event.accepted = true;
                    }
                    onActiveFocusChanged: if (!activeFocus && input.editing) input.stop()
                }

                Connections {
                    target: input.provider
                    ignoreUnknownSignals: true
                    function onCompleted(key, text) {
                        if (key !== input.row?.key || !input.editing) return;
                        field.text = text;
                        field.cursorPosition = text.length;
                    }
                }

                IconButton {
                    id: eye
                    visible: input.secret
                    anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
                    icon: input.reveal ? "eye-off" : "eye"
                    onClicked: {
                        input.reveal = !input.reveal;
                        if (input.editing) field.forceActiveFocus();
                    }
                }
            }
        }

        BarText {
            Layout.fillWidth: true
            visible: text !== ""
            text: input.error || input.row?.error || (input.row?.hint ?? "")
            bold: false
            wrapMode: Text.Wrap
            font.pixelSize: Theme.font.size.small
            color: input.error || input.row?.error ? Theme.colors.error : Theme.colors.outline
        }
    }

    Connections {
        target: input.provider
        ignoreUnknownSignals: true
        function onInputRequested(key) { if (key === input.row?.key) input.edit(); }
    }
    Connections {
        target: Launcher
        function onInPageChanged() { if (!Launcher.inPage && input.editing) input.finish(); }
    }
}
