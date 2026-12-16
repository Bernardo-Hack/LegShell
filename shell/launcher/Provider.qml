import Quickshell
import QtQuick
import "../config/TimeUtil.js" as TimeUtil

Scope {
    property string key

    property string name
    property string icon
    property string shortcut: ""

    property int maxInAll: 5

    property bool inTabs: true
    property string tab: ""
    property string prefix: ""
    property bool top: false

    property bool allNeedsQuery: false

    property Component preview: null
    property Component listBar: null
    function handleKey(event): bool { return false; }

    property string hint: "⏎ open"

    function search(query: string, limit: int): var { return []; }

    function activate(item, alt: bool) { return false; }

    function adjust(item, step: int) {}
    function canWheel(item): bool { return false; }
    function wheel(item, step: int) {}

    function navigate(item, step: int) {}

    function hasPage(item): bool { return false; }
    function enterPage(item) {}
    function canAdjust(item, step: int): bool { return false; }

    function remove(item): bool { return false; }

    function pin(item): bool { return false; }

    property bool canRemoveAll: false
    function removeAll() {}

    function normalize(text: string): string {
        return TimeUtil.normalize(text);
    }
}
