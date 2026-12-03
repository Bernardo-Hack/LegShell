import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import "../../config/TimeUtil.js" as TimeUtil

// Month calendar that opens under the bar's date (above it, with the bar at
// the bottom). Lives in components/ on purpose: next to bar/widgets/Date.qml,
// "Date" would mean that widget instead of JavaScript's Date.
//   ‹ / › or the wheel or ←/→ = previous / next month
//   click on the month's name, or Home = back to today      esc = close
BarPopup {
    id: root

    // The month shown: its first day
    // (a JS Date: set when it opens, as a plain value — not bound to the clock)
    property var month: firstOf(new Date())

    function firstOf(d) {
        const t = new Date(d);   // Time.date may come in as a QDateTime: make it a JS Date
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

    // Names follow the interface language
    readonly property var locale: Qt.locale(Preferences.language === "en" ? "en_US" : "pt_BR")
    // Sunday first in pt_BR and en_US (Locale gives 0 = Sunday ... 6 = Saturday)
    readonly property int firstWeekday: locale.firstDayOfWeek % 7

    // The 42 days of the grid (6 weeks), starting on the week of the 1st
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

        // The wheel changes the month (up = previous, like scrolling back)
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

        // ‹  dezembro de 2026  ›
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
                    // "Dezembro de 2026" / "December 2026"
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

        // Weekday initials + the days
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

        // Today, in full: "quarta-feira, 2 de dezembro de 2026"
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

    // Day cell size: grows with the text
    readonly property int cell: Math.round(Theme.font.size.normal * 2.6)
}
