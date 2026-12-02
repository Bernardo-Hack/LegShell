import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services
import "../Calc.js" as Calc

// Calculator: typing math in "All" ("12*7+3", "15% de 80", "sqrt(2)")
// shows the result at the top. No tab of its own.
//   ⏎ copy the result   ⇧⏎ paste it into the window that was focused
Provider {
    id: root

    key: "calc"
    name: I18n.t("Calculadora")
    icon: "calculator"
    inTabs: false
    top: true
    maxInAll: 1
    allNeedsQuery: true
    hint: I18n.t("⏎ copiar   ⇧⏎ colar")

    function search(text: string): var {
        const value = Calc.evaluate(text);
        if (value === null) return [];
        const shown = Calc.format(value, Preferences.language);
        return [{
            key: "calc:result",
            title: "= " + shown,
            subtitle: text.trim(),
            icon: "calculator",
            copyText: Calc.plain(value, Preferences.language),
            provider: root
        }];
    }

    function activate(item, alt: bool) {
        if (alt) Clipboard.pasteText(item.copyText);
        else Clipboard.copyText(item.copyText);
    }
}
