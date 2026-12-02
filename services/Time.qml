pragma Singleton

import Quickshell
import QtQuick

// Clock service: the SystemClock exists only once and everyone reads from here.
Singleton {
    id: root

    // "date" is a JS Date object: each widget formats it however it wants.
    // It changes every SECOND: use it only for what shows seconds.
    readonly property alias date: clock.date
    // The same, changing once a MINUTE: for hh:mm, today's date, "5 min ago"...
    // (a binding on it re-runs 60× less often than one on `date`)
    readonly property alias minute: minuteClock.date

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
    SystemClock {
        id: minuteClock
        precision: SystemClock.Minutes
    }
}
