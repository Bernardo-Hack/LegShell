pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.config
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
// Each app can be left out (Configurações → Aplicativos → Tema dos apps,
// Preferences.appThemeOn): its file is deleted, so the app goes back to its own
// colors (kitty is told to reload; the others when reopened). KDE's colors are
// in the shared kdeglobals: turned off, they're only no longer updated. And
// "system" off leaves gsettings alone.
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

    // Each app's files (Preferences.appThemeNames; kde and system have none to delete)
    readonly property var appFiles: ({
        gtk: [gtk3, gtk4], qt: [qt], kitty: [kitty], alacritty: [alacritty],
        btop: [btop], vscode: [vscodeJson, vscode], zsh: [p10k]
    })
    function on(app: string): bool { return Preferences.appThemeOn(app); }

    Connections {
        target: Preferences
        function onAppThemesOffChanged() { root.writeAll(); }
    }

    // Deletes the files of the apps turned off (the ones still there), then
    // re-reads them (empty now: turned on again, they're written anew)
    Process {
        id: remover
        property var files: []
        onExited: {
            for (const f of files) f.reload();
            if (files.includes(kitty)) Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);
        }
    }
    function removeOff() {
        if (remover.running) return;
        const files = [];
        for (const app in appFiles)
            if (!on(app)) files.push(...appFiles[app].filter(f => f.text() !== ""));
        if (files.length === 0) return;
        remover.files = files;
        remover.command = ["rm", "-f", "--", ...files.map(f => f.path)];
        remover.running = true;
    }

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

        if (on("gtk")) {
            put(gtk3, Templates.gtk(c, 3));
            put(gtk4, Templates.gtk(c, 4));
        }
        if (on("alacritty")) put(alacritty, Templates.alacritty(c, t));
        if (on("btop")) put(btop, Templates.btop(c, t));
        if (on("qt")) put(qt, Templates.qt(c, dark));
        if (on("vscode")) {
            put(vscodeJson, Templates.vscodeJson(c, t, dark));   // before the list: the extension rebuilds when the list changes
            put(vscode, Templates.vscodeColors(c, t, dark));
        }
        if (on("zsh")) put(p10k, Templates.p10k(c, t));
        if (on("kde")) {
            put(kdeScheme, Templates.kdeScheme(c, dark));
            kdeglobals.reload();   // other programs write it too: start from what's there now
            put(kdeglobals, Templates.kdeglobals(kdeglobals.text(), c, dark));
        }

        // kitty re-reads its config (and the include) on SIGUSR1
        if (on("kitty") && put(kitty, Templates.kitty(c, t, kittyOpacity())))
            Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty"]);

        removeOff();

        // Dark / light for GTK, the portals (browsers, Electron) and libadwaita
        const mode = dark ? "dark" : "light";
        if (!on("system")) appliedMode = "";   // turned on again: set it again
        else if (mode !== appliedMode) {
            appliedMode = mode;
            Quickshell.execDetached(["sh", "-c",
                `gsettings set org.gnome.desktop.interface color-scheme prefer-${mode};`
                + `gsettings set org.gnome.desktop.interface gtk-theme ${dark ? "adw-gtk3-dark" : "adw-gtk3"}`]);
        }
    }

    // ===== Is each app reading its file? =====
    // Checked when Configurações → Aplicativos opens (checkSetup): app →
    //   "ok"       installed, and its config reads the file
    //   "unset"    installed, but its config doesn't read it yet
    //   "missing"  not installed
    // (no entry: not checked yet; kde and system aren't checked)
    property var setup: ({})
    function checkSetup() {
        if (!setupCheck.running) setupCheck.running = true;
    }
    Process {
        id: setupCheck
        command: ["sh", "-c", `
            c="\${XDG_CONFIG_HOME:-$HOME/.config}"
            # check <app> <program> <its config> <what in it reads our file>
            check() {
                if ! command -v "$2" >/dev/null 2>&1; then echo "$1 missing"
                elif grep -qs -- "$4" "$3"; then echo "$1 ok"
                else echo "$1 unset"; fi
            }
            check gtk true "$c/gtk-3.0/gtk.css" quickshell.css
            check qt qt6ct "$c/qt6ct/qt6ct.conf" quickshell.conf
            check kitty kitty "$c/kitty/kitty.conf" quickshell.conf
            check alacritty alacritty "$c/alacritty/alacritty.toml" quickshell.toml
            check btop btop "$c/btop/btop.conf" quickshell
            if [ ! -f "$HOME/.p10k.zsh" ]; then echo "zsh missing"
            else check zsh zsh "\${ZDOTDIR:-$HOME}/.zshrc" assets/p10k.zsh; fi
            if ls -d "$HOME"/.vscode-oss/extensions/haikalllp.matugen-theme* "$HOME"/.vscode/extensions/haikalllp.matugen-theme* >/dev/null 2>&1; then echo "vscode ok"
            elif command -v codium >/dev/null 2>&1 || command -v code >/dev/null 2>&1; then echo "vscode unset"
            else echo "vscode missing"; fi
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.trim().split("\n")) {
                    const [app, state] = line.split(" ");
                    if (app && state) found[app] = state;
                }
                root.setup = found;
            }
        }
    }

    // qs -c legshell ipc call appthemes apply   → rewrites everything now
    IpcHandler {
        target: "appthemes"
        function apply(): void { root.writeAll(); }
    }
}
