import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services
import "../Calc.js" as Calc

// Calculator: typing math in "All" ("12*7+3", "15% de 80", "sqrt(2)") or a
// conversion ("10 km em mi", "30 °C to F") shows the result at the top. No tab
// of its own.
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
        // "10 km em mi" first: a conversion
        const converted = Calc.convert(text);
        const value = converted ? converted.value : Calc.evaluate(text);
        if (value === null) return [];
        // Conversions: 4 decimals are plenty ("6,2137 mi")
        const decimals = converted ? 4 : 10;
        const shown = Calc.format(value, Preferences.language, decimals) + (converted ? " " + converted.unit : "");
        return [{
            key: "calc:result",
            title: "= " + shown,
            subtitle: text.trim(),
            icon: converted ? "ruler" : "calculator",
            copyText: Calc.plain(value, Preferences.language, decimals),
            provider: root
        }];
    }

    function activate(item, alt: bool) {
        if (alt) Clipboard.pasteText(item.copyText);
        else Clipboard.copyText(item.copyText);
    }
}
