#!/usr/bin/env python3
"""Gera theme/Icons.qml a partir do codepoints.json do pacote lucide-static.

Para atualizar o Lucide:
    cd /tmp && npm pack lucide-static && tar xzf lucide-static-*.tgz
    cp package/font/lucide.ttf ~/.config/quickshell/assets/fonts/
    python3 ~/.config/quickshell/tools/gen-lucide-icons.py package/font/codepoints.json
"""
import json
import sys
from pathlib import Path

if len(sys.argv) < 2:
    sys.exit(__doc__)

codepoints = json.loads(Path(sys.argv[1]).read_text())
out = Path(__file__).resolve().parent.parent / "theme" / "Icons.qml"
version = sys.argv[2] if len(sys.argv) > 2 else "?"

entries = ",\n".join(
    f'        "{name}": "\\u{cp:04x}"' for name, cp in sorted(codepoints.items())
)

out.write_text(f"""pragma Singleton

import Quickshell
import QtQuick

// ARQUIVO GERADO por tools/gen-lucide-icons.py - não edite o mapa na mão.
// Lucide {version} ({len(codepoints)} ícones). Nomes: https://lucide.dev/icons
//
// Normalmente você não usa isso direto, e sim o componente:
//   import qs.components
//   Icon {{ name: "volume-2" }}
Singleton {{
    id: root

    // Nome da família da fonte, pronto depois que o FontLoader carregar.
    readonly property string fontFamily: loader.name

    FontLoader {{
        id: loader
        source: Qt.resolvedUrl("../assets/fonts/lucide.ttf")
    }}

    // Retorna o caractere do ícone, ou o "?" do Lucide se o nome não existir.
    function get(name: string): string {{
        const glyph = map[name];
        if (glyph === undefined) {{
            console.warn(`Icons: ícone desconhecido "${{name}}"`);
            return map["circle-question-mark"] ?? "?";
        }}
        return glyph;
    }}

    readonly property var map: ({{
{entries}
    }})
}}
""")
print(f"{out}: {len(codepoints)} ícones")
