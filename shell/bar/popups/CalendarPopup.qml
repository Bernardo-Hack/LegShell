import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import "../../config/TimeUtil.js" as TimeUtil

BarPopup {
    id: root

    property var month: firstOf(new Date())

    function firstOf(d) {
        const t = new Date(d);
        return new Date(t.getFullYear(), t.getMonth(), 1);
    }
    function step(months) { month = new Date(month.getFullYear(), month.getMonth() + months, 1); }
    function today() { month = firstOf(Time.date); }

    onOpened: today()
    onKeyPressed: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp) step(-1);
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown) step(1);
        else if (event.key === Qt.Key_Home) today();
        else return;
        event.accepted = true;
    }

    readonly property var locale: Qt.locale(Preferences.language === "en" ? "en_US" : "pt_BR")
    readonly property int firstWeekday: locale.firstDayOfWeek % 7

    readonly property var days: {
        const first = month;
        if (!first) return [];
        const start = new Date(first.getFullYear(), first.getMonth(), 1 - ((first.getDay() - firstWeekday + 7) % 7));
        const list = [];
        for (let i = 0; i < 42; i++)
            list.push(new Date(start.getFullYear(), start.getMonth(), start.getDate() + i));
        return list;
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    ColumnLayout {
        id: content
        spacing: Theme.spacing.sm

        WheelHandler {
            property real accum: 0
            onWheel: event => {
                accum += event.angleDelta.y;
                if (Math.abs(accum) >= 120) {
                    root.step(accum > 0 ? -1 : 1);
                    accum = 0;
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing.sm

            IconButton { icon: "chevron-left"; onClicked: root.step(-1) }

            Item {
                Layout.fillWidth: true
                implicitHeight: title.implicitHeight

                BarText {
                    id: title
                    anchors.centerIn: parent
                    text: {
                        const name = root.locale.standaloneMonthName(root.month.getMonth(), Locale.LongFormat);
                        const year = root.month.getFullYear();
                        const cap = TimeUtil.capitalize(name);
                        return Preferences.language === "en" ? `${cap} ${year}` : `${cap} de ${year}`;
                    }
                    color: titleMouse.containsMouse ? Theme.colors.primary : Theme.colors.surfaceText
                }
                MouseArea {
                    id: titleMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.today()
                }
            }

            IconButton { icon: "chevron-right"; onClicked: root.step(1) }
        }

        GridLayout {
            columns: 7
            columnSpacing: Theme.spacing.xs
            rowSpacing: Theme.spacing.xs

            Repeater {
                model: 7
                BarText {
                    required property int index
                    Layout.preferredWidth: root.cell
                    horizontalAlignment: Text.AlignHCenter
                    text: root.locale.dayName((root.firstWeekday + index) % 7, Locale.NarrowFormat).toUpperCase()
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.outline
                }
            }

            Repeater {
                model: root.days

                Rectangle {
                    id: day
                    required property var modelData
                    readonly property bool inMonth: modelData.getMonth() === root.month.getMonth()
                    readonly property bool isToday: root.sameDay(modelData, new Date(Time.minute))
                    readonly property bool weekend: modelData.getDay() === 0 || modelData.getDay() === 6

                    Layout.preferredWidth: root.cell
                    Layout.preferredHeight: root.cell
                    radius: Theme.radius.pill(height)
                    color: isToday ? Theme.colors.primary : "transparent"

                    BarText {
                        anchors.centerIn: parent
                        text: day.modelData.getDate()
                        bold: day.isToday
                        color: day.isToday ? Theme.colors.primaryText
                            : !day.inMonth ? Qt.alpha(Theme.colors.outline, 0.6)
                            : day.weekend ? Theme.colors.surfaceVariantText
                            : Theme.colors.surfaceText
                    }
                }
            }
        }

        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Theme.spacing.xs
            text: {
                const s = Time.minute.toLocaleDateString(root.locale, Locale.LongFormat);
                return TimeUtil.capitalize(s);
            }
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.surfaceVariantText
        }
    }

    readonly property int cell: Math.round(Theme.font.size.normal * 2.6)
}
