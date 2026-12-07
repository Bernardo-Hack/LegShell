import Quickshell
import QtQuick
import qs.config
import qs.launcher
import qs.services
import "../Calc.js" as Calc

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
        const converted = Calc.convert(text);
        const value = converted ? converted.value : Calc.evaluate(text);
        if (value === null) return [];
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
