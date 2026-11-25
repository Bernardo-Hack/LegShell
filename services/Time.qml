pragma Singleton

import Quickshell
import QtQuick

// Clock service: the SystemClock exists only once and everyone reads from here.
Singleton {
    id: root

    // "date" is a JS Date object: each widget formats it however it wants.
    readonly property alias date: clock.date

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
}
