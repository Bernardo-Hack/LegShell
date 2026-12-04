import Quickshell.Io
import QtQuick

// A settings / state file: a FileView holding a JsonAdapter, saved whenever
// one of its properties changes, and re-read when the file is edited by hand.
//
//   JsonStore {
//       path: Quickshell.statePath("nightlight.json")
//       JsonAdapter {
//           id: settings
//           property int temperature: 4500
//       }
//   }
//
// - Missing file (first run) → created with the adapter's defaults.
// - Changes are saved once at the end of the current step (see onAdapterUpdated).
// - Our OWN write's change notice is ignored for a second: re-reading the
//   file right then can undo a property set in between — two properties
//   changed in a row lost the second one (palette + source in theme.json,
//   two quick ± clicks...).
FileView {
    id: root

    property real lastWrite: 0

    blockLoading: true      // read before the first frame
    watchChanges: true      // edited by hand → re-read
    printErrors: false      // (a missing file is normal on the first run)

    onFileChanged: if (Date.now() - lastWrite > 1000) reload()
    // Saved at the end of the current step, not right away: several changes in a
    // row become ONE write (Qt.callLater merges calls), and writing in the middle
    // of them made a list read back stale ("a", "b", "c" pushed in a row saved
    // as ["c", "a"])
    onAdapterUpdated: Qt.callLater(save)
    onLoadFailed: error => {
        if (error === FileViewError.FileNotFound) save();
    }

    function save() {
        lastWrite = Date.now();
        writeAdapter();
    }
}
