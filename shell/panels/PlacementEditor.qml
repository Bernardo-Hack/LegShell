import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services

// Placing a panel by hand (services/Placement.qml): a preview of the panel over
// the monitor, to drag where you want it, plus a floating toolbar with its x/y.
//   drag = move (sticks to the center and the edges; hold ⇧ to drag freely)
//   ←↑↓→ = 1 px (⇧ = 10 px)   ⏎ = save   esc = cancel
//   launcher: also resized, by its right/bottom edges and corner (or Alt+←↑↓→),
//   and the line between the list and the preview drags to split its width
// x/y are the panel's top-left corner, in px from the monitor's top-left.
Scope {
    LazyLoader {
        active: Placement.active

        PanelWindow {
            id: window

            // The monitor it opened on (doesn't follow the focus while open)
            screen: Quickshell.screens.find(s => s.name === Placement.screenName) ?? Quickshell.screens[0]

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-placement"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            readonly property string panel: Placement.panel
            readonly property bool isOsd: panel === "osd"
            readonly property bool isLauncher: panel === "launcher"

            // Launcher size (the others' size comes from their content)
            property real gw: 0
            property real gh: 0
            readonly property int minW: Preferences.minLauncherWidth
            readonly property int minH: Preferences.minLauncherHeight
            // How much of the launcher's width the list takes, in %
            property real gl: Preferences.launcherList
            function setList(v) {
                gl = clamp(Math.round(v), Preferences.minLauncherList, Preferences.maxLauncherList);
            }

            // Dragging an edge: up to the screen's edge. Typed / default size
            // (slide = true): up to the screen's size, sliding it back inside.
            function resizeTo(w, h, slide) {
                gw = clamp(Math.round(w), minW, slide ? width : width - gx);
                gh = clamp(Math.round(h), minH, slide ? height : height - gy);
                if (slide) moveTo(gx, gy, false);
            }

            // ===== Where the preview is (top-left, in the monitor's px) =====
            property real gx: 0
            property real gy: 0
            readonly property real maxX: Math.max(0, width - ghost.width)
            readonly property real maxY: Math.max(0, height - ghost.height)
            property bool placed: false    // starting place set (needs the sizes first)
            property bool dragging: false

            function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

            // Spots it sticks to: the edges (clear of the bar), and the center
            // (no bar on this monitor: nothing to keep clear of)
            readonly property int barHeight: Preferences.barShown(screen?.name ?? "") ? Theme.bar.heightOf(screen?.name ?? "") : 0
            readonly property string barAt: Preferences.barPositionOf(screen?.name ?? "")
            readonly property int barTop: barAt === "top" ? barHeight : 0
            readonly property int barBottom: barAt === "bottom" ? barHeight : 0
            readonly property int barLeft: barAt === "left" ? barHeight : 0
            readonly property int barRight: barAt === "right" ? barHeight : 0
            // (the notifications' own margins, from Theme.panels)
            readonly property int edgeX: Theme.panels.notificationMarginX
            readonly property int edgeY: Theme.panels.notificationMarginY
            readonly property var xSpots: [0, barLeft + edgeX, Math.round(maxX / 2), maxX - barRight - edgeX, maxX]
            readonly property var ySpots: [0, barTop + edgeY, Math.round(maxY / 2), maxY - barBottom - edgeY, maxY]
                .concat(isLauncher ? [launcherTop] : [])
            readonly property int snapDistance: 12

            function snap(v, spots) {
                const near = spots.find(s => Math.abs(v - s) <= snapDistance);
                return near ?? v;
            }

            function moveTo(x, y, magnetic) {
                let nx = clamp(Math.round(x), 0, maxX);
                let ny = clamp(Math.round(y), 0, maxY);
                if (magnetic) {
                    nx = snap(nx, xSpots);
                    ny = snap(ny, ySpots);
                }
                gx = nx;
                gy = ny;
            }

            // Where the panel is now, as a starting point: its custom place, or
            // where its preset ("bottom-left", "top"...) puts it. Only once the
            // window covers the monitor: before the compositor sizes it, it has
            // a small size of its own, which cut the launcher to its minimum
            // and placed it as on a small screen.
            readonly property bool sized: width > 0 && height > 0
                && Math.abs(width - (screen?.width ?? 0)) <= 1 && Math.abs(height - (screen?.height ?? 0)) <= 1
            function startPlace() {
                if (placed || !sized) return;
                if (isLauncher && gw <= 0) {
                    // Its size first (the same clamping as AppLauncher)
                    gw = clamp(Preferences.launcherWidth || Launcher.defaultWidth, minW, width - 32);
                    gh = clamp(Preferences.launcherHeight || Launcher.defaultHeight, minH, height - 32);
                }
                if (ghost.width <= 0) return;
                placed = true;
                const custom = Preferences.customPosition(panel);
                const current = Preferences.position(panel);
                if (custom && current === "custom") return moveTo(custom.x, custom.y, false);
                if (isLauncher)
                    return moveTo(maxX / 2, current === "top" ? launcherTop : maxY / 2, false);
                if (isOsd) {
                    const m = Theme.panels.osdMargin;
                    const y = current === "top" ? m : current === "center" ? maxY / 2 : maxY - m;
                    return moveTo(maxX / 2, y, false);
                }
                const [v, h] = current.split("-");
                moveTo(h === "left" ? edgeX : h === "right" ? maxX - edgeX : maxX / 2,
                       v === "top" ? barTop + edgeY : maxY - barBottom - edgeY, false);
            }
            onSizedChanged: Qt.callLater(startPlace)

            // Where the launcher's "top" preset puts it (as in AppLauncher)
            readonly property int launcherTop: barTop + Theme.panels.launcherTopOffset

            // Left centered (or at the top preset): saved as that preset, so it
            // stays centered on a monitor of another size
            function save() {
                const centeredX = gx === Math.round(maxX / 2);
                const place = !isLauncher || !centeredX ? "custom"
                    : gy === Math.round(maxY / 2) ? "center"
                    : gy === launcherTop ? "top"
                    : "custom";
                Placement.save(gx, gy, gw, gh, gl, place);
            }

            // ===== Dimmed screen (a click on it brings the preview there) =====
            Rectangle {
                id: dim
                anchors.fill: parent
                color: Qt.alpha("black", 0.35)

                MouseArea {
                    anchors.fill: parent
                    onClicked: mouse => {
                        window.moveTo(mouse.x - ghost.width / 2, mouse.y - ghost.height / 2, true);
                        keys.forceActiveFocus();
                    }
                }
            }

            // Guides: the screen's center lines, while the preview sits on them
            Rectangle {
                visible: window.dragging && window.gx === Math.round(window.maxX / 2)
                x: Math.round(window.width / 2)
                width: 1
                height: parent.height
                color: Theme.colors.primary
            }
            Rectangle {
                visible: window.dragging && window.gy === Math.round(window.maxY / 2)
                y: Math.round(window.height / 2)
                width: parent.width
                height: 1
                color: Theme.colors.primary
            }

            // ===== Keys =====
            Item {
                id: keys
                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    const step = event.modifiers & Qt.ShiftModifier ? 10 : 1;
                    const resize = window.isLauncher && (event.modifiers & Qt.AltModifier);
                    if (resize && event.key === Qt.Key_Left) window.resizeTo(window.gw - step, window.gh);
                    else if (resize && event.key === Qt.Key_Right) window.resizeTo(window.gw + step, window.gh);
                    else if (resize && event.key === Qt.Key_Up) window.resizeTo(window.gw, window.gh - step);
                    else if (resize && event.key === Qt.Key_Down) window.resizeTo(window.gw, window.gh + step);
                    else if (event.key === Qt.Key_Left) window.moveTo(window.gx - step, window.gy, false);
                    else if (event.key === Qt.Key_Right) window.moveTo(window.gx + step, window.gy, false);
                    else if (event.key === Qt.Key_Up) window.moveTo(window.gx, window.gy - step, false);
                    else if (event.key === Qt.Key_Down) window.moveTo(window.gx, window.gy + step, false);
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) window.save();
                    else if (event.key === Qt.Key_Escape) Placement.cancel();
                    else return;
                    event.accepted = true;
                }
            }

            // ===== The preview: looks like the real panel =====
            Surface {
                id: ghost

                x: window.gx
                y: window.gy
                width: window.isLauncher ? window.gw : window.isOsd ? osdRow.implicitWidth + Theme.spacing.xl * 2 : Theme.panels.notificationWidth
                height: window.isLauncher ? window.gh : window.isOsd ? Theme.panels.osdHeight : noteRow.implicitHeight + Theme.spacing.lg * 2
                onWidthChanged: Qt.callLater(window.startPlace)
                radius: window.isOsd ? Theme.radius.pill(height) : Theme.radius.lg
                border.width: 2
                border.color: Theme.colors.primary

                // A notification (sample)
                RowLayout {
                    id: noteRow
                    visible: !window.isOsd && !window.isLauncher
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.spacing.lg }
                    spacing: Theme.spacing.md

                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: Theme.radius.md
                        color: Theme.colors.surfaceVariant
                        Icon { anchors.centerIn: parent; name: "bell"; size: 20; color: Theme.colors.primary }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.spacing.xs
                        BarText {
                            text: I18n.t("Notificações")
                            bold: false
                            font.pixelSize: Theme.font.size.small
                            color: Theme.colors.surfaceVariantText
                        }
                        BarText { text: I18n.t("Exemplo de notificação") }
                        BarText {
                            Layout.fillWidth: true
                            text: I18n.t("Arraste para onde ela deve aparecer")
                            bold: false
                            elide: Text.ElideRight
                            color: Theme.colors.surfaceVariantText
                        }
                    }
                }

                // The OSD (sample: volume at 50%)
                RowLayout {
                    id: osdRow
                    visible: window.isOsd
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md
                    Icon { name: "volume-2"; size: 20; color: Theme.colors.secondary }
                    Rectangle {
                        implicitWidth: Theme.panels.osdBarWidth
                        implicitHeight: 6
                        radius: 3
                        color: Theme.colors.surfaceVariant
                        Rectangle { width: parent.width / 2; height: parent.height; radius: 3; color: Theme.colors.primary }
                    }
                    BarText { text: "50%"; Layout.preferredWidth: Theme.panels.osdLabelWidth; horizontalAlignment: Text.AlignRight }
                }

                // The launcher (sample): tabs, search, list + preview, footer
                ColumnLayout {
                    visible: window.isLauncher
                    anchors { fill: parent; margins: Theme.spacing.md }
                    spacing: Theme.spacing.sm
                    clip: true
                    // Over the drag area below: only the divider takes clicks,
                    // the rest falls through to it
                    z: 1

                    RowLayout {
                        spacing: Theme.spacing.sm
                        Repeater {
                            model: 6
                            Rectangle {
                                required property int index
                                implicitWidth: 96
                                implicitHeight: Theme.font.size.small + 16
                                radius: Theme.radius.pill(height)
                                color: index === 0 ? Qt.alpha(Theme.colors.primary, 0.2) : Theme.colors.surfaceVariant
                            }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: Theme.radius.md
                        color: Theme.colors.surfaceVariant
                        BarText {
                            anchors { left: parent.left; leftMargin: Theme.spacing.md; verticalCenter: parent.verticalCenter }
                            text: I18n.t("Launcher") + " · " + Math.round(window.gw) + " × " + Math.round(window.gh)
                            color: Theme.colors.surfaceVariantText
                        }
                    }
                    RowLayout {
                        id: sampleRow
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.spacing.md
                        // The same split as AppLauncher: the list gets gl% of what's
                        // left after the separator and its gaps
                        readonly property real splitWidth: width - spacing * 2 - 1
                        // (an Item, not a layout: a layout inside a layout fills by
                        // default, which would ignore this width and take all the room)
                        Item {
                            id: sampleList
                            Layout.preferredWidth: Math.round(sampleRow.splitWidth * window.gl / 100)
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: Theme.spacing.sm
                                Repeater {
                                    model: 8
                                    Rectangle {
                                        required property int index
                                        Layout.fillWidth: true
                                        implicitHeight: 36
                                        radius: Theme.radius.md
                                        color: index === 0 ? Theme.colors.surfaceVariant : Qt.alpha(Theme.colors.surfaceVariant, 0.45)
                                    }
                                }
                                Item { Layout.fillHeight: true }
                            }

                            LabelPill { text: I18n.t("lista") + " " + Math.round(window.gl) + "%" }
                        }
                        // The separator: drag it to split the width
                        Rectangle {
                            Layout.fillHeight: true
                            implicitWidth: 1
                            color: divider.containsMouse || divider.pressed ? Theme.colors.primary : Qt.alpha(Theme.colors.outline, 0.5)

                            // A grip in the middle, so it reads as draggable
                            Rectangle {
                                anchors.centerIn: parent
                                width: 6
                                height: 40
                                radius: 3
                                color: parent.color
                            }

                            MouseArea {
                                id: divider
                                anchors { fill: parent; leftMargin: -8; rightMargin: -8 }
                                hoverEnabled: true
                                cursorShape: Qt.SplitHCursor
                                onPressed: keys.forceActiveFocus()
                                onPositionChanged: mouse => {
                                    if (!pressed) return;
                                    const p = mapToItem(sampleRow, mouse.x, mouse.y);
                                    window.setList((p.x - sampleRow.spacing) / sampleRow.splitWidth * 100);
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.radius.md
                            color: Qt.alpha(Theme.colors.surfaceVariant, 0.45)

                            LabelPill { text: I18n.t("prévia") + " " + (100 - Math.round(window.gl)) + "%" }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point grab
                    onPressed: mouse => {
                        grab = Qt.point(mouse.x, mouse.y);
                        window.dragging = true;
                        keys.forceActiveFocus();
                    }
                    onPositionChanged: mouse => {
                        if (!pressed) return;
                        const p = mapToItem(window.contentItem, mouse.x, mouse.y);
                        window.moveTo(p.x - grab.x, p.y - grab.y, !(mouse.modifiers & Qt.ShiftModifier));
                    }
                    onReleased: window.dragging = false
                }

                // Launcher: resize by the right edge, the bottom edge and the corner
                Repeater {
                    model: window.isLauncher ? [
                        { w: true, h: false, cursor: Qt.SizeHorCursor },
                        { w: false, h: true, cursor: Qt.SizeVerCursor },
                        { w: true, h: true, cursor: Qt.SizeFDiagCursor }
                    ] : []

                    MouseArea {
                        id: handle
                        required property var modelData
                        x: modelData.w ? ghost.width - 8 : 0
                        y: modelData.h ? ghost.height - 8 : 0
                        width: modelData.w ? 16 : ghost.width - 8
                        height: modelData.h ? 16 : ghost.height - 8
                        cursorShape: modelData.cursor
                        property point start
                        property size startSize
                        onPressed: mouse => {
                            start = mapToItem(window.contentItem, mouse.x, mouse.y);
                            startSize = Qt.size(window.gw, window.gh);
                            keys.forceActiveFocus();
                        }
                        onPositionChanged: mouse => {
                            if (!pressed) return;
                            const p = mapToItem(window.contentItem, mouse.x, mouse.y);
                            window.resizeTo(modelData.w ? startSize.width + p.x - start.x : window.gw,
                                            modelData.h ? startSize.height + p.y - start.y : window.gh);
                        }
                    }
                }
            }

            // ===== Floating toolbar =====
            // Bottom center, or the top when the preview is down there; drag it by
            // the grip to put it anywhere (then it stays where you left it).
            Surface {
                id: toolbar

                property bool moved: false
                readonly property bool atTop: window.gy + ghost.height > window.height - height - 96

                implicitWidth: bar.implicitWidth + Theme.spacing.md * 2
                implicitHeight: bar.implicitHeight + Theme.spacing.sm * 2
                // (dragging it assigns x/y, which replaces these bindings for good)
                x: Math.round((window.width - width) / 2)
                y: atTop ? window.barTop + 48 : window.height - height - window.barBottom - 48
                Behavior on y { enabled: !toolbar.moved; Anim {} }
                radius: Theme.radius.lg

                PanelEnter { target: toolbar; backdrop: dim; running: true }

                MouseArea { anchors.fill: parent }   // clicks here don't reach the screen below

                RowLayout {
                    id: bar
                    anchors.centerIn: parent
                    spacing: Theme.spacing.md

                    // Grip
                    Icon {
                        name: "grip-vertical"
                        size: 16
                        color: Theme.colors.outline
                        MouseArea {
                            anchors { fill: parent; margins: -6 }
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            property point grab
                            onPressed: mouse => grab = mapToItem(toolbar, mouse.x, mouse.y)
                            onPositionChanged: mouse => {
                                if (!pressed) return;
                                const p = mapToItem(window.contentItem, mouse.x, mouse.y);
                                toolbar.moved = true;
                                toolbar.x = window.clamp(p.x - grab.x, 0, window.width - toolbar.width);
                                toolbar.y = window.clamp(p.y - grab.y, 0, window.height - toolbar.height);
                            }
                        }
                    }

                    Icon {
                        name: window.isLauncher ? "layout-grid" : window.isOsd ? "volume-2" : "bell"
                        size: 16
                        color: Theme.colors.primary
                    }
                    ColumnLayout {
                        spacing: 0
                        BarText {
                            text: window.isLauncher ? I18n.t("Launcher") : window.isOsd ? I18n.t("Indicador de volume/brilho") : I18n.t("Notificações")
                        }
                        BarText {
                            text: window.isLauncher
                                ? I18n.t("arraste · bordas: tamanho · linha do meio: lista · ←↑↓→ mover, Alt+←↑↓→ tamanho (⇧ 10)")
                                : I18n.t("arraste · ←↑↓→ 1 px (⇧ 10) · ⇧ ao arrastar: sem ímã")
                            bold: false
                            font.pixelSize: Theme.font.size.small
                            color: Theme.colors.surfaceVariantText
                        }
                    }

                    Rectangle { implicitWidth: 1; implicitHeight: 28; color: Qt.alpha(Theme.colors.outline, 0.5) }

                    // X and Y (+ width and height for the launcher)
                    Repeater {
                        model: window.isLauncher ? ["x", "y", "w", "h", "list"] : ["x", "y"]

                        RowLayout {
                            id: coord
                            required property string modelData
                            readonly property bool isSize: modelData === "w" || modelData === "h" || modelData === "list"
                            readonly property real value: ({ x: window.gx, y: window.gy, w: window.gw, h: window.gh, list: window.gl })[modelData]
                            spacing: Theme.spacing.xs

                            BarText {
                                text: ({ x: "X", y: "Y", w: I18n.t("L"), h: I18n.t("A"), list: I18n.t("Lista %") })[coord.modelData]
                                color: Theme.colors.surfaceVariantText
                            }

                            Rectangle {
                                implicitWidth: 64
                                implicitHeight: 28
                                radius: Theme.radius.md
                                color: Qt.alpha(Theme.colors.surface, 0.85)
                                border.width: 1
                                border.color: field.activeFocus ? Theme.colors.primary : Qt.alpha(Theme.colors.outline, 0.5)

                                TextInput {
                                    id: field
                                    anchors { fill: parent; leftMargin: Theme.spacing.sm; rightMargin: Theme.spacing.sm }
                                    verticalAlignment: TextInput.AlignVCenter
                                    horizontalAlignment: TextInput.AlignRight
                                    color: Theme.colors.surfaceText
                                    selectionColor: Qt.alpha(Theme.colors.primary, 0.4)
                                    font.family: Theme.font.family
                                    font.pixelSize: Theme.font.size.normal
                                    selectByMouse: true
                                    validator: IntValidator { bottom: 0; top: 16384 }

                                    // Follows the preview; "rev" re-syncs it after typing
                                    // (e.g. 5000 → the most that fits)
                                    property int rev: 0
                                    text: rev >= 0 ? String(Math.round(coord.value)) : ""

                                    function set(v) {
                                        if (isNaN(v)) return;
                                        if (coord.modelData === "x") window.moveTo(v, window.gy, false);
                                        else if (coord.modelData === "y") window.moveTo(window.gx, v, false);
                                        else if (coord.modelData === "w") window.resizeTo(v, window.gh, true);
                                        else if (coord.modelData === "list") window.setList(v);
                                        else window.resizeTo(window.gw, v, true);
                                    }
                                    // Position: follows each key. Size: only when done typing
                                    // ("1" on the way to "1100" would jump to the minimum).
                                    onTextEdited: if (!coord.isSize && text !== "") set(parseInt(text))
                                    onEditingFinished: {
                                        if (coord.isSize) set(parseInt(text));
                                        rev++;
                                    }
                                    onActiveFocusChanged: if (activeFocus) selectAll()

                                    Keys.onPressed: event => {
                                        const step = event.modifiers & Qt.ShiftModifier ? 10 : 1;
                                        if (event.key === Qt.Key_Up) set(coord.value + step);
                                        else if (event.key === Qt.Key_Down) set(coord.value - step);
                                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                            set(parseInt(text));
                                            window.save();
                                        }
                                        else if (event.key === Qt.Key_Escape) Placement.cancel();
                                        else return;
                                        event.accepted = true;
                                    }
                                }
                            }
                        }
                    }

                    Rectangle { implicitWidth: 1; implicitHeight: 28; color: Qt.alpha(Theme.colors.outline, 0.5) }

                    PillButton {
                        visible: window.isLauncher
                        text: I18n.t("Tamanho padrão")
                        accent: Theme.colors.surfaceVariantText
                        onClicked: {
                            window.resizeTo(Math.min(Launcher.defaultWidth, window.width - 32),
                                            Math.min(Launcher.defaultHeight, window.height - 32), true);
                            window.setList(Preferences.defaultLauncherList);
                        }
                    }
                    PillButton {
                        text: I18n.t("Centralizar")
                        accent: Theme.colors.surfaceVariantText
                        onClicked: window.moveTo(window.maxX / 2, window.maxY / 2, false)
                    }
                    PillButton {
                        text: I18n.t("Cancelar")
                        accent: Theme.colors.surfaceVariantText
                        onClicked: Placement.cancel()
                    }
                    PillButton {
                        text: I18n.t("Salvar")
                        onClicked: window.save()
                    }
                }
            }
        }
    }
}
