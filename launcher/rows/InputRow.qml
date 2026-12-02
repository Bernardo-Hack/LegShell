import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.launcher

// --- time: start/end of the automatic schedule (− / + in 15 min steps) ---
// --- input: a text field (a city, a date...) ---
// row: { title, icon, value (shown / where editing starts), placeholder,
//        hint (under it) }. ⏎ or a click edits it; there ⏎ hands the text to
// provider.submitRow(row, text) (it returns "" when done, or what's wrong),
// esc / ↑↓ leave it as it was. The launcher's search field gets the keys back.
PageRow {
    id: input
    body: inputBody
    clickable: true
    onActivated: input.edit()

    property bool editing: false
    property string error: ""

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
    // Back to showing the row's value (edit() replaced that binding)
    function stop() {
        editing = false;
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

            Icon { name: input.row?.icon ?? ""; size: 16; color: Theme.colors.surfaceVariantText }
            BarText { text: input.row?.title ?? "" }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Theme.font.size.normal + 16
                radius: Theme.radius.md
                color: Qt.alpha(Theme.colors.surface, 0.85)
                border.width: 1
                border.color: input.editing ? Theme.colors.primary : Qt.alpha(Theme.colors.outline, 0.5)

                TextInput {
                    id: field
                    anchors { fill: parent; leftMargin: Theme.spacing.md; rightMargin: Theme.spacing.md }
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: Theme.colors.surfaceText
                    selectionColor: Qt.alpha(Theme.colors.primary, 0.4)
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size.normal
                    selectByMouse: true
                    readOnly: !input.editing
                    // Not editing: shows the value (it follows the provider)
                    text: input.row?.value ?? ""
                    onTextEdited: input.error = ""

                    BarText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: input.row?.placeholder ?? ""
                        bold: false
                        color: Theme.colors.outline
                    }

                    // A click on the field edits it right away
                    MouseArea {
                        anchors.fill: parent
                        enabled: !input.editing
                        cursorShape: Qt.IBeamCursor
                        onClicked: input.edit()
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) input.submit();
                        else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                            input.error = "";
                            input.finish();
                        } else return;
                        event.accepted = true;
                    }
                    onActiveFocusChanged: if (!activeFocus && input.editing) input.stop()
                }
            }
        }

        BarText {
            Layout.fillWidth: true
            visible: text !== ""
            text: input.error || (input.row?.hint ?? "")
            bold: false
            wrapMode: Text.Wrap
            font.pixelSize: Theme.font.size.small
            color: input.error ? Theme.colors.error : Theme.colors.outline
        }
    }

    // ⏎ on this row (from the launcher)
    Connections {
        target: input.provider
        ignoreUnknownSignals: true
        function onInputRequested(key) { if (key === input.row?.key) input.edit(); }
    }
    // Leaving the page / closing the launcher stops editing
    Connections {
        target: Launcher
        function onInPageChanged() { if (!Launcher.inPage && input.editing) input.finish(); }
    }
}
