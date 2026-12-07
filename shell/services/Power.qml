pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick

// Power profile (power-profiles-daemon, through UPower's PowerProfiles) and
// the laptop battery, for the launcher's Hardware → Energia page.
//
// Profile names are the same as powerprofilesctl: power-saver / balanced / performance.
Singleton {
    id: root

    // ===== Power profile =====
    readonly property var allNames: ["power-saver", "balanced", "performance"]
    readonly property var enums: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]

    // Some machines have no "performance" profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    readonly property var names: hasPerformance ? allNames : allNames.slice(0, 2)

    readonly property string profile: allNames[enums.indexOf(PowerProfiles.profile)] ?? "balanced"

    // Why "performance" is being held back right now ("" = it isn't)
    readonly property string degradation:
        PowerProfiles.degradationReason === PerformanceDegradationReason.HighTemperature ? "temperature"
        : PowerProfiles.degradationReason === PerformanceDegradationReason.LapDetected ? "lap"
        : ""

    // Apps holding a profile (e.g. a game asking for "performance"): [{ app, profile, reason }]
    readonly property var holds: Array.from(PowerProfiles.holds ?? []).map(h => ({
        app: h.applicationId,
        profile: allNames[enums.indexOf(h.profile)] ?? "",
        reason: h.reason
    }))

    function set(name: string): bool {
        const i = names.indexOf(name);
        if (i < 0) return false;
        PowerProfiles.profile = enums[i];
        return true;
    }

    // step +1 = towards performance, -1 = towards power-saver (stops at the ends)
    function change(step: int) {
        const i = Math.max(0, Math.min(names.length - 1, names.indexOf(profile) + step));
        set(names[i]);
    }

    // ===== Battery (laptops) =====
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: (battery?.isLaptopBattery ?? false) && battery.isPresent

    // qs -c legshell ipc call powerprofile set performance | up | down | get
    IpcHandler {
        target: "powerprofile"

        function set(name: string): string {
            if (!root.set(name)) return `invalid profile "${name}". Valid: ${root.names.join(", ")}`;
            return "ok";
        }
        function up(): void { root.change(1); }
        function down(): void { root.change(-1); }
        function get(): string {
            return root.profile + (root.degradation ? ` (performance degraded: ${root.degradation})` : "");
        }
    }
}
