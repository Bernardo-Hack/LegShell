import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Screenshot overlay (started by services/Screenshot.qml): one window per
// monitor showing that monitor FROZEN, dimmed, where you pick what to capture.
//   drag = area   click = the window under the cursor (or the whole screen)
//   Enter = whole screen   Esc / right click = cancel   Shift held = only copy
//
// How the picture is cut: "crop" below is a ShaderEffectSource showing just the
// selected part of the frozen frame; grabToImage() renders exactly that item
// (without the dimming, border or labels around it) into a PNG.
Scope {
    LazyLoader {
        active: Screenshot.active

        Variants {
            model: Quickshell.screens

            PanelWindow {
                id: win

                required property var modelData
                screen: modelData

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "qs-screenshot"
                // Only the focused monitor's window takes the keyboard (Esc/Enter)
                WlrLayershell.keyboardFocus: focusedScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                color: "transparent"

                readonly property bool focusedScreen: modelData.name === (Hyprland.focusedMonitor?.name ?? "")
                readonly property real dpr: modelData.devicePixelRatio ?? 1

                // ===== The frozen frame =====
                // live: false = ONE frame, taken when the window is created. The window
                // is still fully transparent at that moment, so it doesn't show up in it.
                ScreencopyView {
                    id: shot
                    anchors.fill: parent
                    captureSource: win.modelData
                    live: false
                    opacity: hasContent ? 1 : 0
                }

                // "screen" mode: no choosing, grab the focused monitor as soon as it's frozen
                Connections {
                    target: shot
                    function onHasContentChanged() {
                        if (shot.hasContent && win.focusedScreen && Screenshot.mode === "screen")
                            win.capture(Qt.rect(0, 0, win.width, win.height), false);
                    }
                }

                // ===== Selection =====
                property point start: Qt.point(0, 0)
                property point end: Qt.point(0, 0)
                property bool dragging: false
                property rect hovered: Qt.rect(0, 0, 0, 0)   // window under the mouse (local coords)
                property bool capturing: false

                readonly property rect dragRect: snap(Qt.rect(
                    Math.min(start.x, end.x), Math.min(start.y, end.y),
                    Math.abs(end.x - start.x), Math.abs(end.y - start.y)))

                // Puts a rectangle on whole (physical) pixels. The mouse reports
                // FRACTIONAL positions; a crop starting mid-pixel makes the GPU blend
                // each pixel with its neighbour = a blurry print. Grows outwards
                // (top-left down, bottom-right up), so nothing selected is lost.
                function snap(r: rect): rect {
                    const left = Math.floor(r.x * dpr) / dpr, top = Math.floor(r.y * dpr) / dpr;
                    const right = Math.ceil((r.x + r.width) * dpr) / dpr, bottom = Math.ceil((r.y + r.height) * dpr) / dpr;
                    return Qt.rect(left, top, right - left, bottom - top);
                }

                // What would be captured right now
                readonly property rect selection: capturing ? captureRect
                    : dragging ? dragRect : hovered

                property rect captureRect: Qt.rect(0, 0, 0, 0)

                // Window under a local point, clipped to this monitor
                function windowRectAt(x: real, y: real): rect {
                    const w = Screenshot.windowAt(x + modelData.x, y + modelData.y);
                    if (!w) return Qt.rect(0, 0, 0, 0);
                    const left = Math.max(0, w.x - modelData.x), top = Math.max(0, w.y - modelData.y);
                    const right = Math.min(width, w.x - modelData.x + w.w), bottom = Math.min(height, w.y - modelData.y + w.h);
                    return Qt.rect(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
                }

                function capture(area: rect, copyOnly: bool) {
                    if (capturing || area.width < 2 || area.height < 2) return;
                    const r = snap(area);
                    capturing = true;
                    captureRect = r;
                    // Wait one frame so "crop" has moved to the new rectangle, then grab it.
                    Qt.callLater(() => crop.grabToImage(result => {
                        if (result.saveToFile(Screenshot.tempFile)) Screenshot.deliver(copyOnly);
                        else Screenshot.cancel();
                    }, Qt.size(Math.round(r.width * dpr), Math.round(r.height * dpr))));
                }

                // The selected part, undimmed (and what gets saved)
                ShaderEffectSource {
                    id: crop
                    x: win.selection.x
                    y: win.selection.y
                    width: win.selection.width
                    height: win.selection.height
                    visible: shot.hasContent && width > 0 && height > 0
                    sourceItem: shot
                    sourceRect: win.selection
                }

                // ===== Dimming around the selection (4 rectangles) =====
                Item {
                    anchors.fill: parent
                    visible: shot.hasContent && !win.capturing
                    readonly property rect s: win.selection
                    readonly property color dim: Qt.alpha("black", 0.45)

                    Rectangle { x: 0; y: 0; width: parent.width; height: parent.s.y; color: parent.dim }
                    Rectangle { x: 0; y: parent.s.y + parent.s.height; width: parent.width; height: parent.height - y; color: parent.dim }
                    Rectangle { x: 0; y: parent.s.y; width: parent.s.x; height: parent.s.height; color: parent.dim }
                    Rectangle { x: parent.s.x + parent.s.width; y: parent.s.y; width: parent.width - x; height: parent.s.height; color: parent.dim }
                }

                // ===== Selection border + size =====
                Rectangle {
                    visible: shot.hasContent && !win.capturing && win.selection.width > 0
                    x: win.selection.x - 1
                    y: win.selection.y - 1
                    width: win.selection.width + 2
                    height: win.selection.height + 2
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.colors.primary

                    Rectangle {
                        // Above the selection; below it when there's no room above
                        y: parent.y > 30 ? -height - 6 : parent.height + 6
                        implicitWidth: sizeText.implicitWidth + Theme.spacing.md * 2
                        implicitHeight: Theme.font.size.small + 12
                        radius: Theme.radius.pill(height)
                        color: Theme.colors.panel

                        BarText {
                            id: sizeText
                            anchors.centerIn: parent
                            text: `${Math.round(win.selection.width * win.dpr)} × ${Math.round(win.selection.height * win.dpr)}`
                            font.pixelSize: Theme.font.size.small
                        }
                    }
                }

                // ===== Hints (focused monitor only) =====
                Rectangle {
                    visible: shot.hasContent && !win.capturing && win.focusedScreen && Screenshot.mode === "region"
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 48
                    implicitWidth: hints.implicitWidth + Theme.spacing.xl * 2
                    implicitHeight: 36
                    radius: Theme.radius.pill(height)
                    color: Theme.colors.panel
                    border.width: 1
                    border.color: Qt.alpha(Theme.colors.outline, 0.5)

                    RowLayout {
                        id: hints
                        anchors.centerIn: parent
                        spacing: Theme.spacing.md
                        Icon { name: "camera"; size: 16; color: Theme.colors.primary }
                        BarText {
                            text: I18n.t("arraste: área   clique: janela   ⏎ tela inteira   ⇧ só copiar   esc cancelar")
                            bold: false
                            font.pixelSize: Theme.font.size.small
                        }
                    }
                }

                // ===== Mouse =====
                MouseArea {
                    anchors.fill: parent
                    enabled: shot.hasContent && !win.capturing && Screenshot.mode === "region"
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.CrossCursor

                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) return Screenshot.cancel();
                        win.start = win.end = Qt.point(mouse.x, mouse.y);
                        win.dragging = false;
                    }
                    onPositionChanged: mouse => {
                        if (pressed) {
                            win.end = Qt.point(mouse.x, mouse.y);
                            // A few pixels of movement = it's a drag, not a click
                            if (Math.abs(win.end.x - win.start.x) + Math.abs(win.end.y - win.start.y) > 6)
                                win.dragging = true;
                        } else {
                            win.hovered = win.windowRectAt(mouse.x, mouse.y);
                        }
                    }
                    onReleased: mouse => {
                        if (mouse.button !== Qt.LeftButton) return;
                        const copyOnly = (mouse.modifiers & Qt.ShiftModifier) !== 0;
                        if (win.dragging) {
                            win.capture(win.dragRect, copyOnly);
                        } else {
                            // Click: the window under it, or the whole screen if there's none
                            const r = win.windowRectAt(mouse.x, mouse.y);
                            win.capture(r.width > 0 ? r : Qt.rect(0, 0, win.width, win.height), copyOnly);
                        }
                        win.dragging = false;
                    }
                }

                // ===== Keyboard =====
                Item {
                    anchors.fill: parent
                    focus: win.focusedScreen
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            Screenshot.cancel();
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            win.capture(Qt.rect(0, 0, win.width, win.height), (event.modifiers & Qt.ShiftModifier) !== 0);
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }
            }
        }
    }
}
