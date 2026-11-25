pragma Singleton

import Quickshell
import QtQuick

// Serviço de horário: o SystemClock existe uma vez só e todo mundo lê daqui.
Singleton {
    id: root

    // "date" é um objeto JS Date: cada widget formata do jeito que quiser.
    readonly property alias date: clock.date

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }
}
