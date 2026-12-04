#!/usr/bin/env python3
"""Generates shell/theme/Icons.qml from the codepoints.json of the lucide-static package.

To update Lucide:
    cd /tmp && npm pack lucide-static && tar xzf lucide-static-*.tgz
    cp package/font/lucide.ttf <legshell>/shell/assets/fonts/
    python3 <legshell>/tools/gen-lucide-icons.py package/font/codepoints.json
"""
import json
import sys
from pathlib import Path

if len(sys.argv) < 2:
    sys.exit(__doc__)

codepoints = json.loads(Path(sys.argv[1]).read_text())
out = Path(__file__).resolve().parent.parent / "shell" / "theme" / "Icons.qml"
version = sys.argv[2] if len(sys.argv) > 2 else "?"

entries = ",\n".join(
    f'        "{name}": "\\u{cp:04x}"' for name, cp in sorted(codepoints.items())
)

out.write_text(f"""pragma Singleton

import Quickshell
import QtQuick

// GENERATED FILE by tools/gen-lucide-icons.py - don't edit the map by hand.
// Lucide {version} ({len(codepoints)} icons). Names: https://lucide.dev/icons
//
// Usually you don't use this directly, but the component instead:
//   import qs.components
//   Icon {{ name: "volume-2" }}
Singleton {{
    id: root

    // Font family name, ready once the FontLoader has loaded.
    readonly property string fontFamily: loader.name

    FontLoader {{
        id: loader
        source: Qt.resolvedUrl("../assets/fonts/lucide.ttf")
    }}

    // Returns the icon's character, or Lucide's "?" if the name doesn't exist.
    function get(name: string): string {{
        const glyph = map[name];
        if (glyph === undefined) {{
            console.warn(`Icons: unknown icon "${{name}}"`);
            return map["circle-question-mark"] ?? "?";
        }}
        return glyph;
    }}

    readonly property var map: ({{
{entries}
    }})
}}
""")
print(f"{out}: {len(codepoints)} icons")
