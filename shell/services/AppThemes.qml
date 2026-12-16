pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.theme
import "../theme/AppTemplates.js" as Templates

// Makes OTHER apps follow the shell's theme: whenever the colors change, it
// rewrites their color files (built in theme/AppTemplates.js):
//
//   GTK 3 / 4   ~/.config/gtk-3.0/quickshell.css, gtk-4.0/quickshell.css   (imported by gtk.css)
//   kitty       ~/.config/kitty/themes/quickshell.conf                       (include in kitty.conf)
//   alacritty   ~/.config/alacritty/themes/quickshell.toml                   (import in alacritty.toml)
//   btop        ~/.config/btop/themes/quickshell.theme                       (color_theme in btop.conf)
//   Qt          ~/.config/qt6ct/colors/quickshell.conf                       (color_scheme_path in qt6ct.conf)
//   KDE apps    ~/.local/share/color-schemes/quickshell.colors + the color sections of kdeglobals
//   VSCodium    ~/.cache/matugen/vscode-colors(.json)                        (for the "Matugen Theme" extension)
//   p10k        ~/.config/legshell/p10k-colors.zsh                           (read by assets/p10k.zsh, sourced in ~/.zshrc)
//
// kitty in light mode: its background_opacity goes up to at least
// kittyLightOpacity (the user's own value from kitty.conf, if higher, stays).
// A see-through light terminal shows the wallpaper through it, which greys the
// background and halves the contrast of the text; dark ones don't suffer that.
// In dark mode the file sets no opacity, so kitty.conf's applies. This only
// works while kitty.conf has the include AFTER its own background_opacity.
//
// Live: kitty (gets SIGUSR1), alacritty and the VSCodium extension (they watch
// the file), and zsh with Powerlevel10k (at its next prompt). The others pick the colors up when reopened. Dark/light also goes
// to gsettings (color-scheme, gtk-theme), which GTK apps, the portals and
// browsers follow.
//
// Terminal colors: with a palette, the palette's own terminal colors; with the
// wallpaper, real red/green/yellow... tinted towards the theme (Templates.terminalFrom).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property bool dark: ColorScheme.settings.mode !== "light"

    readonly property var terminal: {
        const fromPalette = ColorScheme.settings.source === "palette"
            ? ColorScheme.paletteData?.[ColorScheme.settings.mode]?.terminal : null;
        return fromPalette?.normal ? fromPalette : Templates.terminalFrom(ColorScheme.colors, dark);
    }

    // Colors change in bursts (a new wallpaper: matugen, then the cache...):
    // write once things settle.
    Timer {
        id: writeLater
        interval: 600
        onTriggered: root.writeAll()
    }
    Connections {
        target: ColorScheme
        function onColorsChanged() { writeLater.restart(); }
    }
    onTerminalChanged: writeLater.restart()
    Component.onCompleted: writeLater.restart()

    // ===== The files =====
    component Target: FileView {
        blockLoading: true    // text() must be ready to compare
        printErrors: false    // missing = written for the first time
        atomicWrites: true
    }

    Target { id: gtk3;      path: root.home + "/.config/gtk-3.0/quickshell.css" }
    Target { id: gtk4;      path: root.home + "/.config/gtk-4.0/quickshell.css" }
    Target { id: kitty;     path: root.home + "/.config/kitty/themes/quickshell.conf" }
    // The user's kitty.conf, only read: for its background_opacity
    FileView {
        id: kittyConf
        path: root.home + "/.config/kitty/kitty.conf"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: { reload(); writeLater.restart(); }
    }
    readonly property real kittyLightOpacity: 0.9

    // background_opacity for the kitty theme: null (leave kitty.conf's) in dark mode
    function kittyOpacity() {
        if (dark) return null;
        const m = (kittyConf.text() ?? "").match(/^\s*background_opacity\s+([\d.]+)/m);
        const own = m ? parseFloat(m[1]) : 1;
        return Math.max(isNaN(own) ? 1 : own, kittyLightOpacity);
    }
    Target { id: alacritty; path: root.home + "/.config/alacritty/themes/quickshell.toml" }
    Target { id: btop;      path: root.home + "/.config/btop/themes/quickshell.theme" }
    Target { id: qt;        path: root.home + "/.config/qt6ct/colors/quickshell.conf" }
    Target { id: kdeScheme; path: root.home + "/.local/share/color-schemes/quickshell.colors" }
    Target { id: kdeglobals; path: root.home + "/.config/kdeglobals" }
    Target { id: vscode;     path: root.home + "/.cache/matugen/vscode-colors" }
    Target { id: vscodeJson; path: root.home + "/.cache/matugen/vscode-colors.json" }
    Target { id: p10k;       path: root.home + "/.config/legshell/p10k-colors.zsh" }

    // Writes only what changed (true = it did write)
    function put(file, text: string): bool {
        if (file.text() === text) return false;
        file.setText(text);
        return true;
    }

    property string appliedMode: ""

    function writeAll() {
        const c = ColorScheme.colors;
        const t = terminal;
        if (!c?.primary || !t?.normal) return;

        put(gtk3, Templates.gtk(c, 3));
        put(gtk4, Templates.gtk(c, 4));
        put(alacritty, Templates.alacritty(c, t));
        put(btop, Templates.btop(c, t));
        put(qt, Templates.qt(c, dark));
        put(kdeScheme, Templates.kdeScheme(c, dark));
        put(vscodeJson, Templates.vscodeJson(c, t, dark));   // before the list: the extension rebuilds when the list changes
        put(vscode, Templates.vscodeColors(c, t, dark));
        put(p10k, Templates.p10k(c, t));
        kdeglobals.reload();   // other programs write it too: start from what's there now
        put(kdeglobals, Templates.kdeglobals(kdeglobals.text(), c, dark));

        // kitty re-reads its config (and the include) on SIGUSR1
        if (put(kitty, Templates.kitty(c, t, kittyOpacity())))
            Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);

        // Dark / light for GTK, the portals (browsers, Electron) and libadwaita
        const mode = dark ? "dark" : "light";
        if (mode !== appliedMode) {
            appliedMode = mode;
            Quickshell.execDetached(["sh", "-c",
                `gsettings set org.gnome.desktop.interface color-scheme prefer-${mode};`
                + `gsettings set org.gnome.desktop.interface gtk-theme ${dark ? "adw-gtk3-dark" : "adw-gtk3"}`]);
        }
    }

    // qs -c legshell ipc call appthemes apply   → rewrites everything now
    IpcHandler {
        target: "appthemes"
        function apply(): void { root.writeAll(); }
    }
}
