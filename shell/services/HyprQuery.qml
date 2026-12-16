import Quickshell.Io
import QtQuick

// One read of Hyprland's state: several `hyprctl <query> -j` in one process,
// put together as one JSON object, { <query>: its answer, ... }.
//
//   HyprQuery {
//       id: reader
//       queries: ["clients", "monitors"]
//       onDone: data => { if (data) use(data.clients, data.monitors); }
//   }
//   reader.running = true
//
// data is null when the answer isn't valid JSON (Hyprland restarting...).
Process {
    id: root

    required property var queries
    signal done(var data)

    command: ["sh", "-c", "printf '{'; " + queries.map((q, i) => (i ? "printf ','; " : "")
        + `printf '"${q}":'; hyprctl ${q} -j; `).join("") + "printf '}'"]

    stdout: StdioCollector {
        onStreamFinished: {
            let data = null;
            try { data = JSON.parse(text); } catch (e) {}
            root.done(data);
        }
    }
}
