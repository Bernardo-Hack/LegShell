pragma Singleton

import Quickshell
import QtQuick

// The bar's floating hints: a small box under (above, with the bar at the
// bottom) the widget the mouse is over, saying what it is / its details.
//   BarTip (bar/parts/BarTip.qml)   reports the hover: show / hide
//   bar/BarTooltip.qml               draws the box, one per bar
// It shows after a short wait; moving on to the next widget while one is
// shown switches at once. No hints while a popup of the bar is open (the
// calendar, the clock panel, a tray menu: AnchoredPopup tells it).
Singleton {
    id: root

    // What it's about (the box hangs from it) and what it says
    property Item item: null
    property string text: ""
    readonly property bool shown: item !== null && text !== "" && ready && !popupOpen

    // The wait is over
    property bool ready: false
    // Open popups. Only the ones still showing count: a popup destroyed while
    // open (its row rebuilt, the launcher closed, a reload) may never get to
    // say it closed, and would block every hint until the shell restarts.
    property var popups: []
    readonly property bool popupOpen: popups.some(p => p?.visible === true)

    function show(target, value: string) {
        if (!value) return hide(target);
        // Forget the popups that are gone (see popups)
        const open = popups.filter(p => p?.visible === true);
        if (open.length !== popups.length) popups = open;
        const quick = ready;   // one was just shown: no wait
        item = target;
        text = value;
        if (!quick) delay.restart();
        linger.stop();
    }
    // The text changed (the volume while scrolling...)
    function update(target, value: string) {
        if (item !== target) return;
        if (value) text = value;
        else hide(target);
    }
    // null = whatever is shown
    function hide(target) {
        if (target && item !== target) return;
        item = null;
        delay.stop();
        // "ready" stays a moment: the next widget's hint shows at once
        if (ready) linger.restart();
    }
    function popupOpened(popup, open: bool) {
        popups = open ? popups.concat([popup]) : popups.filter(p => p !== popup);
        if (open) hide(null);
    }

    Timer {
        id: delay
        interval: 500
        onTriggered: root.ready = true
    }
    Timer {
        id: linger
        interval: 300
        onTriggered: root.ready = false
    }
}
