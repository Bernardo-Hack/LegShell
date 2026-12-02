import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Analog clock that opens under the bar's clock (above it, with the bar at
// the bottom), with the time, today's date and the UTC offset below it.
//   esc / a click anywhere else = close
// The hands only follow the clock while it's open (closed, nothing runs); on
// opening they sweep from 12 to the time.
BarPopup {
    id: root

    // Face size: grows with the text
    readonly property int size: Math.round(Theme.font.size.normal * 16)

    // The time, only while open
    readonly property var now: visible ? new Date(Time.date) : null
    readonly property real seconds: now ? now.getSeconds() : 0
    readonly property real minutes: now ? now.getMinutes() + seconds / 60 : 0
    readonly property real hours: now ? now.getHours() % 12 + minutes / 60 : 0

    // Names follow the interface language
    readonly property var locale: Qt.locale(Preferences.language === "en" ? "en_US" : "pt_BR")

    // "UTC−03:00"
    readonly property string utcOffset: {
        if (!now) return "";
        const off = -now.getTimezoneOffset();
        const abs = Math.abs(off);
        const pad = n => String(n).padStart(2, "0");
        return `UTC${off < 0 ? "−" : "+"}${pad(Math.floor(abs / 60))}:${pad(abs % 60)}`;
    }

    ColumnLayout {
        spacing: Theme.spacing.md

        // ===== The face =====
        Rectangle {
            id: face
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.size
            implicitHeight: root.size
            radius: width / 2
            color: Qt.alpha(Theme.colors.surfaceVariant, 0.6)
            border.width: 1
            border.color: Qt.alpha(Theme.colors.outline, 0.5)

            // 60 ticks: longer and thicker on the hours
            Repeater {
                model: 60
                Item {
                    required property int index
                    readonly property bool hour: index % 5 === 0
                    anchors.fill: parent
                    rotation: index * 6

                    Rectangle {
                        x: (parent.width - width) / 2
                        y: 6
                        width: parent.hour ? 3 : 1
                        height: parent.hour ? root.size * 0.07 : root.size * 0.035
                        radius: width / 2
                        color: parent.hour ? Theme.colors.surfaceText : Theme.colors.outline
                        antialiasing: true
                    }
                }
            }

            // 1–12
            Repeater {
                model: 12
                BarText {
                    required property int index
                    readonly property real angle: (index + 1) * Math.PI / 6
                    readonly property real r: root.size / 2 - root.size * 0.18
                    x: root.size / 2 + r * Math.sin(angle) - width / 2
                    y: root.size / 2 - r * Math.cos(angle) - height / 2
                    text: index + 1
                    font.pixelSize: Theme.font.size.small
                    color: Theme.colors.surfaceVariantText
                }
            }

            // The hands: hour, minute, second. Each is a bar from a bit behind
            // the center to `length` (of the radius), turned `angle` degrees
            // from 12 — always clockwise, so 59 s → 0 s steps forward instead
            // of spinning back. (A fixed model: the 3 stay, only their angles move)
            Repeater {
                model: 3
                Item {
                    id: hand
                    required property int index
                    readonly property real length: [0.5, 0.75, 0.85][index]
                    readonly property real thickness: [5, 3, 1.5][index]

                    anchors.fill: parent
                    rotation: [root.hours * 30, root.minutes * 6, root.seconds * 6][index]
                    Behavior on rotation {
                        RotationAnimation { direction: RotationAnimation.Clockwise; duration: Theme.anim.fast; easing.type: Easing.OutCubic }
                    }

                    Rectangle {
                        readonly property real r: hand.width / 2
                        x: (hand.width - width) / 2
                        y: r - r * hand.length
                        width: hand.thickness
                        height: r * hand.length + r * 0.12   // + a tail past the center
                        radius: width / 2
                        color: hand.index === 2 ? Theme.colors.primary : Theme.colors.surfaceText
                        antialiasing: true
                    }
                }
            }

            // Center cap
            Rectangle {
                anchors.centerIn: parent
                width: 9
                height: 9
                radius: width / 2
                color: Theme.colors.primary
            }
        }

        // ===== Time, date, offset =====
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: root.now ? Qt.formatTime(root.now, "hh:mm:ss") : ""
            font.pixelSize: Theme.font.size.large + 6
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -Theme.spacing.sm
            text: {
                if (!root.now) return "";
                const s = root.now.toLocaleDateString(root.locale, Locale.LongFormat);
                return s.charAt(0).toUpperCase() + s.slice(1);
            }
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.surfaceVariantText
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: -Theme.spacing.sm
            text: root.utcOffset
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
    }
}
