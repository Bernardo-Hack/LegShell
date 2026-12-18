pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The sound cards and their profiles: what pavucontrol's Configuration tab
// shows. A card's profile says which outputs/inputs it gives (the headset's
// "Analog Stereo Output + Mono Input", or Off). Quickshell's Pipewire module
// doesn't expose profiles, so this asks pactl (pipewire-pulse).
//
// It also says which outputs/inputs have nothing plugged in: a device's active
// port (its jack, the HDMI connector) is "not available" then — what
// pavucontrol marks "(unplugged)". Quickshell's nodes don't carry that either.
//
// Read while `watching` is on (the launcher's Áudio page), and again whenever
// pactl reports a card change (a profile switched here or in pavucontrol, a
// card plugged in, a cable plugged into a jack).
//
//   AudioCards.cardOf(node)              the card a device (PwNode) belongs to
//   AudioCards.setProfile(card, profile) switch it
//   AudioCards.unplugged                 node names with nothing plugged in
Singleton {
    id: root

    // [{ id: "46", name: "alsa_card.usb-…", description: "Logi USB Headset",
    //    active: "output:analog-stereo", profiles: [{ name, description }] }]
    // Only the profiles that are available (like pavucontrol's default "Hide
    // unavailable card profiles"), plus the active one even if it isn't.
    property var cards: []
    // ["alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__HDMI1__sink", …]
    // (pactl's sink/source name is the PipeWire node's node.name)
    property var unplugged: []
    property bool watching: false
    onWatchingChanged: if (watching) refresh()

    // A refresh asked while one was running: read once more at the end
    property bool again: false
    function refresh() {
        if (reader.running) again = true;
        else reader.running = true;
    }

    // A device's card: PipeWire's device.id of the node is the card's object.id
    function cardOf(node): var {
        const id = node?.properties?.["device.id"];
        return id === undefined ? null : cards.find(c => c.id === String(id)) ?? null;
    }
    function profileLabel(card, name: string): string {
        return card?.profiles.find(p => p.name === name)?.description ?? name;
    }

    function setProfile(cardName: string, profile: string) {
        setter.command = ["pactl", "set-card-profile", cardName, profile];
        setter.running = true;
    }

    Process {
        id: reader
        // Three JSON lists in one go, split by a "---" line
        command: ["sh", "-c", "pactl -f json list cards; echo; echo ---; pactl -f json list sinks; echo; echo ---; pactl -f json list sources"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [cards, sinks, sources] = text.split("\n---\n");
                try {
                    // ports: [{ name, availability: "available" | "not available" | "availability unknown" }]
                    root.unplugged = [...JSON.parse(sinks), ...JSON.parse(sources)]
                        .filter(d => d.ports?.find(p => p.name === d.active_port)?.availability === "not available")
                        .map(d => d.name);
                } catch (e) {
                    root.unplugged = [];
                }
                try {
                    root.cards = JSON.parse(cards).map(c => ({
                        id: String(c.properties?.["object.id"] ?? c.index),
                        name: c.name,
                        description: c.properties?.["device.description"] ?? c.name,
                        formFactor: c.properties?.["device.form_factor"] ?? "",
                        active: c.active_profile ?? "off",
                        // pactl's profiles are an object { name: { description, available, priority } }
                        profiles: Object.keys(c.profiles ?? {})
                            .map(name => Object.assign({ name }, c.profiles[name]))
                            .filter(p => p.available || p.name === c.active_profile)
                            .sort((a, b) => (a.name === "off" ? -1 : b.name === "off" ? 1 : b.priority - a.priority))
                            .map(p => ({ name: p.name, description: p.description }))
                    }));
                } catch (e) {
                    root.cards = [];
                }
            }
        }
        onExited: if (root.again) {
            root.again = false;
            running = true;
        }
    }

    Process {
        id: setter
        onExited: root.refresh()
    }

    // "Event 'change' on card #46": read again (a moment later, they come in bursts)
    Process {
        running: root.watching
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: line => { if (line.includes(" on card ")) settle.restart(); }
        }
    }
    Timer {
        id: settle
        interval: 200
        onTriggered: root.refresh()
    }
}
