import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Media section preview: what the selected player is playing.
//   ┌───────┐  title / artist / album
//   │ cover │  progress (drag to seek)
//   │       │  controls
//   └───────┘  volume · app
//   spectrum
// (Each app's volume: AppVolumeProvider, under the players in the list)
ColumnLayout {
    id: root

    property var entry // selected item (from the launcher)

    readonly property var player: entry?.player ?? null
    readonly property bool playing: player?.playbackState === MprisPlaybackState.Playing
    readonly property bool hasLength: (player?.lengthSupported ?? false) && player.length > 0

    spacing: Theme.spacing.md

    // MPRIS doesn't notify the position as it advances: ask for it every second
    // while playing (positionChanged() makes the bindings re-read player.position).
    Timer {
        interval: 1000
        repeat: true
        running: root.playing && root.visible
        onTriggered: root.player.positionChanged()
    }

    // Seconds → "3:07" (or "1:02:03")
    function formatTime(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const pad = n => String(n).padStart(2, "0");
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
        return h > 0 ? `${h}:${pad(m)}:${pad(s % 60)}` : `${m}:${pad(s % 60)}`;
    }

    // Empty space above and below (equal): the content sits in the vertical middle
    Item { Layout.fillHeight: true }

    // ===== Nothing playing =====
    ColumnLayout {
        Layout.fillWidth: true
        // (only centered things inside: without this the layout is capped at
        // the text's width and sits on the left)
        Layout.maximumWidth: Number.POSITIVE_INFINITY
        Layout.fillHeight: false
        visible: root.player === null
        spacing: Theme.spacing.md

        Icon {
            Layout.alignment: Qt.AlignHCenter
            name: "music"
            size: 32
            color: Theme.colors.outline
        }
        BarText {
            Layout.alignment: Qt.AlignHCenter
            text: I18n.t("Nada tocando")
            bold: false
            color: Theme.colors.outline
        }
    }

    // ===== Cover (left) + info and controls (right) =====
    // fillHeight: false — layouts inside layouts stretch to fill the height by
    // default, which would push the controls far below the cover.
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false
        visible: root.player !== null
        spacing: Theme.spacing.lg

        // --- Cover ---
        Rectangle {
            Layout.alignment: Qt.AlignTop
            implicitWidth: 200
            implicitHeight: 200
            radius: Theme.radius.lg
            color: Theme.colors.surfaceVariant
            clip: true

            Icon {
                anchors.centerIn: parent
                visible: cover.status !== Image.Ready
                name: "disc-3"
                size: 64
                color: Theme.colors.outline
            }

            Image {
                id: cover
                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(400, 400)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        // --- Info and controls ---
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: 200   // same height as the cover: controls line up with its bottom
            spacing: Theme.spacing.sm

            // Title / artist / album
            BarText {
                Layout.fillWidth: true
                text: root.player?.trackTitle || root.player?.identity || ""
                font.pixelSize: Theme.font.size.large
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.player?.trackArtist ?? ""
                bold: false
                elide: Text.ElideRight
                color: Theme.colors.surfaceVariantText
            }
            BarText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.player?.trackAlbum ?? ""
                bold: false
                elide: Text.ElideRight
                font.pixelSize: Theme.font.size.small
                color: Theme.colors.outline
            }

            Item { Layout.fillHeight: true } // pushes the controls to the bottom of the cover

            // Progress: slider, then "1:11 ─── 2:29" under it
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.hasLength
                spacing: 2

                Slider {
                    Layout.fillWidth: true
                    enabled: root.player?.canSeek ?? false
                    value: root.hasLength ? root.player.position / root.player.length : 0
                    onMoved: v => { if (root.player.canSeek) root.player.position = v * root.player.length; }
                }
                RowLayout {
                    Layout.fillWidth: true
                    BarText {
                        text: root.formatTime(root.player?.position ?? 0)
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.surfaceVariantText
                    }
                    Item { Layout.fillWidth: true }
                    BarText {
                        text: root.formatTime(root.player?.length ?? 0)
                        bold: false
                        font.pixelSize: Theme.font.size.small
                        color: Theme.colors.surfaceVariantText
                    }
                }
            }

            // Controls
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.spacing.lg

                IconButton {
                    visible: root.player?.shuffleSupported ?? false
                    icon: "shuffle"
                    iconColor: root.player?.shuffle ? Theme.colors.primary : Theme.colors.outline
                    onClicked: root.player.shuffle = !root.player.shuffle
                }
                IconButton {
                    icon: "skip-back"
                    iconSize: 20
                    enabled: root.player?.canGoPrevious ?? false
                    opacity: enabled ? 1 : 0.4
                    onClicked: root.player.previous()
                }

                // Play / pause: the big one
                Rectangle {
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: Theme.radius.pill(height)
                    color: playMouse.containsMouse ? Qt.lighter(Theme.colors.primary, 1.1) : Theme.colors.primary
                    opacity: (root.player?.canTogglePlaying ?? false) ? 1 : 0.4

                    Icon {
                        anchors.centerIn: parent
                        name: root.playing ? "pause" : "play"
                        size: 20
                        color: Theme.colors.primaryText
                    }
                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Media.togglePlaying(root.player)
                    }
                }

                IconButton {
                    icon: "skip-forward"
                    iconSize: 20
                    enabled: root.player?.canGoNext ?? false
                    opacity: enabled ? 1 : 0.4
                    onClicked: root.player.next()
                }
                // Repeat: off → whole list → this track → off
                IconButton {
                    visible: root.player?.loopSupported ?? false
                    icon: root.player?.loopState === MprisLoopState.Track ? "repeat-1" : "repeat"
                    iconColor: root.player?.loopState === MprisLoopState.None ? Theme.colors.outline : Theme.colors.primary
                    onClicked: {
                        const p = root.player;
                        p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                                    : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track
                                    : MprisLoopState.None;
                    }
                }
            }
        }
    }

    // ===== Spectrum (cava, services/Visualizer.qml) =====
    // Low frequencies on the left, high on the right. cava only runs while this
    // is on screen and something is playing.
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.topMargin: Theme.spacing.sm
        implicitHeight: 48
        visible: root.player !== null

        Component.onCompleted: Visualizer.viewers++
        Component.onDestruction: Visualizer.viewers--

        Row {
            id: spectrum
            anchors.fill: parent
            spacing: 3
            visible: Visualizer.installed

            Repeater {
                model: Visualizer.count
                Rectangle {
                    required property int index
                    readonly property real level: Visualizer.bars[index] ?? 0

                    width: (spectrum.width - spectrum.spacing * (Visualizer.count - 1)) / Visualizer.count
                    height: Math.max(2, level * spectrum.height)
                    y: spectrum.height - height          // grows up from the bottom
                    radius: Theme.radius.pill(width)
                    color: Qt.alpha(Theme.colors.primary, 0.35 + 0.65 * level)
                }
            }
        }

        BarText {
            anchors.centerIn: parent
            visible: !Visualizer.installed
            text: I18n.t("O visualizador precisa do cava: sudo pacman -S cava")
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
    }

    // ===== Player volume (some players have their own) + the app =====
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.topMargin: Theme.spacing.sm
        visible: root.player !== null
        spacing: Theme.spacing.md

        Icon {
            visible: root.player?.volumeSupported ?? false
            name: "volume-2"
            size: 16
            color: Theme.colors.surfaceVariantText
        }
        Slider {
            Layout.fillWidth: true
            visible: root.player?.volumeSupported ?? false
            value: root.player?.volume ?? 0
            onMoved: v => root.player.volume = v
        }
        BarText {
            visible: root.player?.volumeSupported ?? false
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
            text: Math.round((root.player?.volume ?? 0) * 100) + "%"
            font.pixelSize: Theme.font.size.small
        }
        Item {
            Layout.fillWidth: true
            visible: !(root.player?.volumeSupported ?? false)
        }
        BarText {
            text: root.player?.identity ?? ""
            bold: false
            font.pixelSize: Theme.font.size.small
            color: Theme.colors.outline
        }
    }

    Item { Layout.fillHeight: true } // (the other half of the centering)
}
