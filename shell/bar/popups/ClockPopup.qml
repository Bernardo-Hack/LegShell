import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.config
import qs.theme
import qs.components
import qs.services
import "../../config/TimeUtil.js" as TimeUtil

BarPopup {
    id: root

    readonly property int size: Math.round(Theme.font.size.normal * 16)

    property int page: 0
    property int shownPage: 0
    onPageChanged: {
        if (!visible) {
            switching.stop();
            pagesBox.opacity = 1;
            shownPage = page;
        } else {
            switching.restart();
        }
    }
    SequentialAnimation {
        id: switching
        NumberAnimation { target: pagesBox; property: "opacity"; to: 0; duration: Theme.anim.fast / 2; easing.type: Easing.InQuad }
        ScriptAction { script: root.shownPage = root.page }
        NumberAnimation { target: pagesBox; property: "opacity"; to: 1; duration: Theme.anim.fast; easing.type: Easing.OutQuad }
    }
    readonly property var pages: [I18n.t("Relógio"), I18n.t("Timer"), I18n.t("Cronômetro")]

    Binding { target: Timers; property: "fine"; value: root.shownPage === 2; when: root.visible }

    onOpened: {
        if (Timers.timerActive && page === 0) {
            page = 1;
            switching.stop();
            pagesBox.opacity = 1;
            shownPage = 1;
        }
        Weather.refresh(false);
    }

    onKeyPressed: event => {
        const k = event.key;
        if (k === Qt.Key_Tab) page = (page + 1) % 3;
        else if (k === Qt.Key_Backtab) page = (page + 2) % 3;
        else if (k >= Qt.Key_1 && k <= Qt.Key_3) page = k - Qt.Key_1;
        else if (k === Qt.Key_Space && page === 1) Timers.toggleTimer();
        else if (k === Qt.Key_Space && page === 2) Timers.toggleStopwatch();
        else if (k === Qt.Key_R && page === 1) Timers.resetTimer();
        else if (k === Qt.Key_R && page === 2) Timers.resetStopwatch();
        else if (k === Qt.Key_L && page === 2) Timers.lap();
        else if (k === Qt.Key_Up && page === 1) Timers.addDuration(60);
        else if (k === Qt.Key_Down && page === 1) Timers.addDuration(-60);
        else return;
        event.accepted = true;
    }

    readonly property var now: visible && shownPage === 0 ? new Date(Time.date) : null
    readonly property real seconds: now ? now.getSeconds() : 0
    readonly property real minutes: now ? now.getMinutes() + seconds / 60 : 0
    readonly property real hours: now ? now.getHours() % 12 + minutes / 60 : 0

    readonly property var locale: Qt.locale(Preferences.language === "en" ? "en_US" : "pt_BR")

    readonly property string utcOffset: now ? TimeUtil.utcOffset(now) : ""

    ColumnLayout {
        spacing: Theme.spacing.md

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: root.size + Theme.spacing.xl * 2
            implicitHeight: Theme.font.size.small + 18
            radius: Theme.radius.pill(height)
            color: Qt.alpha(Theme.colors.surfaceVariant, 0.6)

            RowLayout {
                anchors { fill: parent; margins: 3 }
                spacing: 0

                Repeater {
                    model: root.pages
                    Rectangle {
                        id: pageTab
                        required property string modelData
                        required property int index
                        readonly property bool active: root.page === index
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radius.pill(height)
                        color: active ? Qt.alpha(Theme.colors.primary, 0.22)
                             : tabMouse.containsMouse ? Theme.colors.surfaceVariant : "transparent"
                        Behavior on color { ColorAnim { duration: Theme.anim.fast } }

                        BarText {
                            anchors.centerIn: parent
                            text: pageTab.modelData
                            font.pixelSize: Theme.font.size.small
                            color: pageTab.active ? Theme.colors.primary : Theme.colors.surfaceVariantText
                        }
                        Rectangle {
                            visible: (pageTab.index === 1 && Timers.timerActive) || (pageTab.index === 2 && Timers.stopwatchActive)
                            anchors { right: parent.right; rightMargin: Theme.spacing.md; verticalCenter: parent.verticalCenter }
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.colors.primary
                        }
                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.page = pageTab.index
                        }
                    }
                }
            }
        }

        ColumnLayout {
            id: pagesBox
            Layout.fillWidth: true
            Layout.maximumWidth: Number.POSITIVE_INFINITY
            spacing: 0

            Loader {
                active: root.visible && root.shownPage === 0
                visible: active
                Layout.fillWidth: true
                Layout.maximumWidth: Number.POSITIVE_INFINITY
                sourceComponent: ColumnLayout {
                    spacing: Theme.spacing.md

                    Rectangle {
                        id: face
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: root.size
                        implicitHeight: root.size
                        radius: width / 2
                        color: Qt.alpha(Theme.colors.surfaceVariant, 0.6)
                        border.width: 1
                        border.color: Qt.alpha(Theme.colors.outline, 0.5)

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
                                    height: r * hand.length + r * 0.12
                                    radius: width / 2
                                    color: hand.index === 2 ? Theme.colors.primary : Theme.colors.surfaceText
                                    antialiasing: true
                                }
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 9
                            height: 9
                            radius: width / 2
                            color: Theme.colors.primary
                        }
                    }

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
                            return TimeUtil.capitalize(s);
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

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: weather.implicitHeight + Theme.spacing.md * 2
                        radius: Theme.radius.md
                        color: Qt.alpha(Theme.colors.surfaceVariant, 0.6)

                        ColumnLayout {
                            id: weather
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.md }
                            spacing: Theme.spacing.sm

                            readonly property var now: Weather.current
                            readonly property var look: now ? Weather.describe(now.code, now.isDay) : null

                            BarText {
                                Layout.fillWidth: true
                                visible: !weather.now
                                text: !Weather.place ? I18n.t("Clima: escolha a cidade em Configurações → Clima")
                                    : Weather.error ? I18n.t("Clima indisponível (%1)", Weather.error)
                                    : I18n.t("Carregando o clima…")
                                bold: false
                                wrapMode: Text.Wrap
                                horizontalAlignment: Text.AlignHCenter
                                font.pixelSize: Theme.font.size.small
                                color: Theme.colors.surfaceVariantText
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: weather.now !== null
                                spacing: Theme.spacing.md

                                Icon { name: weather.look?.icon ?? ""; size: 32; color: Theme.colors.primary }
                                BarText {
                                    text: weather.now ? Weather.degrees(weather.now.temp) : ""
                                    font.pixelSize: Theme.font.size.large + 8
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    BarText {
                                        Layout.fillWidth: true
                                        text: weather.look?.text ?? ""
                                        elide: Text.ElideRight
                                        font.pixelSize: Theme.font.size.small
                                    }
                                    BarText {
                                        Layout.fillWidth: true
                                        text: weather.now
                                            ? I18n.t("Sensação %1 · %2", Weather.degrees(weather.now.feels), Weather.place?.name ?? "")
                                            : ""
                                        bold: false
                                        elide: Text.ElideRight
                                        font.pixelSize: Theme.font.size.small
                                        color: Theme.colors.surfaceVariantText
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: weather.now !== null && Weather.days.length > 0
                                spacing: 0
                                Repeater {
                                    model: Weather.days
                                    ColumnLayout {
                                        id: day
                                        required property var modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        Layout.maximumWidth: Number.POSITIVE_INFINITY
                                        Layout.preferredWidth: 1
                                        spacing: 2
                                        BarText {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: day.index === 0 ? I18n.t("Hoje")
                                                : root.locale.dayName(day.modelData.date.getDay(), Locale.ShortFormat).replace(".", "")
                                            bold: false
                                            font.pixelSize: Theme.font.size.small
                                            color: Theme.colors.surfaceVariantText
                                        }
                                        Icon {
                                            Layout.alignment: Qt.AlignHCenter
                                            name: Weather.describe(day.modelData.code, true).icon
                                            size: 18
                                            color: Theme.colors.surfaceText
                                        }
                                        BarText {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: Weather.degrees(day.modelData.max) + " " + Weather.degrees(day.modelData.min)
                                            bold: false
                                            font.pixelSize: Theme.font.size.small
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Loader {
                active: root.visible && root.shownPage === 1
                visible: active
                Layout.fillWidth: true
                Layout.maximumWidth: Number.POSITIVE_INFINITY
                sourceComponent: ColumnLayout {
                    spacing: Theme.spacing.md

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: root.size
                        implicitHeight: root.size

                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Qt.alpha(Theme.colors.surfaceVariant, 0.9)
                                strokeWidth: 8
                                fillColor: "transparent"
                                PathAngleArc {
                                    centerX: root.size / 2; centerY: root.size / 2
                                    radiusX: root.size / 2 - 6; radiusY: root.size / 2 - 6
                                    startAngle: 0; sweepAngle: 360
                                }
                            }
                            ShapePath {
                                strokeColor: Timers.timerPaused ? Theme.colors.outline : Theme.colors.primary
                                strokeWidth: 8
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathAngleArc {
                                    centerX: root.size / 2; centerY: root.size / 2
                                    radiusX: root.size / 2 - 6; radiusY: root.size / 2 - 6
                                    startAngle: -90
                                    sweepAngle: 360 * (Timers.timerActive ? Timers.timerFraction : 1)
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Theme.spacing.xs

                            BarText {
                                Layout.alignment: Qt.AlignHCenter
                                text: Timers.timerText()
                                font.pixelSize: Theme.font.size.large + 14
                                color: Timers.timerPaused ? Theme.colors.surfaceVariantText : Theme.colors.surfaceText
                            }
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                visible: !Timers.timerActive
                                spacing: Theme.spacing.sm
                                IconButton { icon: "minus"; onClicked: Timers.addDuration(-60) }
                                BarText {
                                    text: I18n.t("1 min")
                                    bold: false
                                    font.pixelSize: Theme.font.size.small
                                    color: Theme.colors.outline
                                }
                                IconButton { icon: "plus"; onClicked: Timers.addDuration(60) }
                            }
                            BarText {
                                Layout.alignment: Qt.AlignHCenter
                                visible: Timers.timerPaused
                                text: I18n.t("pausado")
                                bold: false
                                font.pixelSize: Theme.font.size.small
                                color: Theme.colors.outline
                            }
                        }

                        WheelHandler {
                            enabled: !Timers.timerActive
                            property real accum: 0
                            onWheel: event => {
                                accum += event.angleDelta.y;
                                if (Math.abs(accum) >= 120) {
                                    Timers.addDuration(accum > 0 ? 60 : -60);
                                    accum = 0;
                                }
                            }
                        }
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.preferredWidth: root.size
                        visible: !Timers.timerActive
                        spacing: Theme.spacing.xs
                        Repeater {
                            model: [1, 3, 5, 10, 15, 25, 30, 60]
                            PillButton {
                                required property int modelData
                                text: modelData + " min"
                                accent: Timers.duration === modelData * 60 ? Theme.colors.primary : Theme.colors.surfaceVariantText
                                onClicked: Timers.setDuration(modelData * 60)
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theme.spacing.sm
                        PillButton {
                            text: Timers.timerRunning ? I18n.t("Pausar") : Timers.timerPaused ? I18n.t("Continuar") : I18n.t("Iniciar")
                            onClicked: Timers.toggleTimer()
                        }
                        PillButton {
                            visible: Timers.timerActive
                            text: I18n.t("Zerar")
                            accent: Theme.colors.surfaceVariantText
                            onClicked: Timers.resetTimer()
                        }
                    }
                }
            }

            Loader {
                active: root.visible && root.shownPage === 2
                visible: active
                Layout.fillWidth: true
                Layout.maximumWidth: Number.POSITIVE_INFINITY
                sourceComponent: ColumnLayout {
                    spacing: Theme.spacing.md

                    BarText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: Theme.spacing.lg
                        text: Timers.stopwatchText(Timers.stopwatchElapsed)
                        font.pixelSize: Theme.font.size.large + 14
                        font.features: { "tnum": 1 }
                        color: Timers.stopwatchRunning || !Timers.stopwatchActive ? Theme.colors.surfaceText : Theme.colors.surfaceVariantText
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Theme.spacing.sm
                        PillButton {
                            text: Timers.stopwatchRunning ? I18n.t("Pausar") : Timers.stopwatchActive ? I18n.t("Continuar") : I18n.t("Iniciar")
                            onClicked: Timers.toggleStopwatch()
                        }
                        PillButton {
                            visible: Timers.stopwatchRunning
                            text: I18n.t("Volta")
                            accent: Theme.colors.secondary
                            onClicked: Timers.lap()
                        }
                        PillButton {
                            visible: Timers.stopwatchActive && !Timers.stopwatchRunning
                            text: I18n.t("Zerar")
                            accent: Theme.colors.surfaceVariantText
                            onClicked: Timers.resetStopwatch()
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: Timers.laps.length > 0
                        spacing: 2

                        Repeater {
                            model: Timers.laps.map((total, i) => ({
                                n: i + 1, total, split: total - (i > 0 ? Timers.laps[i - 1] : 0)
                            })).reverse().slice(0, 6)

                            RowLayout {
                                id: lapRow
                                required property var modelData
                                Layout.fillWidth: true
                                BarText {
                                    Layout.fillWidth: true
                                    text: I18n.t("Volta %1", lapRow.modelData.n)
                                    bold: false
                                    font.pixelSize: Theme.font.size.small
                                    color: Theme.colors.surfaceVariantText
                                }
                                BarText {
                                    text: Timers.stopwatchText(lapRow.modelData.split)
                                    font.pixelSize: Theme.font.size.small
                                }
                                BarText {
                                    Layout.preferredWidth: root.size * 0.38
                                    horizontalAlignment: Text.AlignRight
                                    text: Timers.stopwatchText(lapRow.modelData.total)
                                    bold: false
                                    font.pixelSize: Theme.font.size.small
                                    color: Theme.colors.outline
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
