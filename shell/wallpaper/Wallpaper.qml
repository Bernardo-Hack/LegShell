import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.theme
import qs.components

// The wallpaper: one window per monitor, on the Background layer (under
// every other window and layer).
//
// The image is ColorScheme.settings.wallpaper — the same one matugen reads
// for the dynamic theme, so the wallpaper and the colors can't disagree.
//
// Changing it cross-fades: the new image loads INVISIBLE on top of the old
// one and only fades in once it's fully decoded (no flash of half an image).
Scope {
    id: root

    readonly property string path: ColorScheme.settings.wallpaper
    readonly property string source: path === "" ? "" : "file://" + path

    // qs -c legshell ipc call wallpaper set <path> | get   (set keeps the color source as it is;
    // for colors from the image too: qs -c legshell ipc call theme setSource wallpaper)
    IpcHandler {
        target: "wallpaper"

        function set(path: string): string {
            const full = ColorScheme.expandHome(path);
            if (!full.startsWith("/")) return `use an absolute path (got "${path}")`;
            ColorScheme.settings.wallpaper = full;
            return "ok";
        }

        function get(): string { return root.path; }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            // Cover the WHOLE screen, including behind the bar
            // (without this it would be pushed below the bar's reserved space).
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "qs-wallpaper"

            // No image (or still loading the first one) → a plain theme color.
            color: Theme.colors.surface

            // Decode the image at the monitor's size, not the file's size:
            // a 4K image on a 1080p screen would otherwise use 4x the memory.
            readonly property size pixelSize: Qt.size(
                modelData.width * modelData.devicePixelRatio,
                modelData.height * modelData.devicePixelRatio)

            // The image on screen now. Its source is set by hand, never bound
            // to root.source: a binding would swap it the moment the path
            // changes, with no fade (the old image gone, the new one popping in).
            Image {
                id: current
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop   // fill the screen, cropping the excess
                sourceSize: window.pixelSize
                asynchronous: true                   // decode off the UI thread
                cache: false                         // each window holds its own copy anyway
                Component.onCompleted: source = root.source   // first image: no fade

                // After a fade, "current" takes over the new image. Once it has
                // finished loading it, hide "next" (it's identical, so no visual change)
                // and empty it: otherwise every monitor keeps the picture decoded TWICE.
                onStatusChanged: {
                    if (status === Image.Ready && `${next.source}` === `${source}`) {
                        next.opacity = 0;
                        next.source = "";
                    }
                }
            }

            // The incoming image, on top of "current".
            Image {
                id: next
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                sourceSize: window.pixelSize
                asynchronous: true
                cache: false
                opacity: 0

                // Only starts the fade when the new image is ready.
                onStatusChanged: {
                    if (status === Image.Ready && `${source}` !== `${current.source}`)
                        fadeIn.start();
                }

                Anim on opacity {
                    id: fadeIn
                    running: false
                    to: 1
                    duration: Theme.anim.fade
                    // Faded in: pass the image to "current" (see its onStatusChanged).
                    onFinished: current.source = next.source
                }
            }

            // The path changed → load it in "next" (the fade starts when it's ready).
            Connections {
                target: root
                function onSourceChanged() {
                    // `${}`: "source" is a url; compare as text, not as objects.
                    if (root.source === `${current.source}`) return;
                    fadeIn.stop();
                    if (root.source === "") {        // wallpaper removed → plain color
                        current.source = "";
                        next.source = "";
                        return;
                    }
                    next.opacity = 0;
                    next.source = root.source;
                }
            }
        }
    }
}
