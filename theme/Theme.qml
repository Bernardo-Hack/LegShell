pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    // Colors
    // Nomes no estilo Material 3 (os mesmos que o Noctalia usa).
    // Regra: "xText" é a cor de texto/ícone pra usar EM CIMA de "x".
    // (Não dá pra chamar de "onX": no QML, nomes "on" + Maiúscula são handlers de sinal.)
    readonly property QtObject colors: QtObject {
        readonly property color primary: "#98a0b3"
        readonly property color primaryText: "#1c1d22"
        readonly property color secondary: "#8d8ea5"
        readonly property color secondaryText: "#1c1d22"
        readonly property color tertiary: "#938fa3"
        readonly property color tertiaryText: "#1c1d22"
        readonly property color error: "#fd4663"
        readonly property color errorText: "#1c1d22"

        readonly property color surface: "#1c1e21"          // fundo da barra / painéis
        readonly property color surfaceText: "#f2f2f3"        // texto principal
        readonly property color surfaceVariant: "#2f3137"   // fundo de "pílulas", botões
        readonly property color surfaceVariantText: "#b0b2b5" // texto secundário
        readonly property color outline: "#656970"          // bordas, separadores
        readonly property color shadow: "#1c1e21"
        readonly property color hover: "#938fa3"
        readonly property color hoverText: "#1c1d22"
    }

    // Fonts
    readonly property QtObject font: QtObject {
        readonly property string family: "Noto Sans Mono"
        readonly property string mono: "FantasqueSansM Nerd Font" // também serve pra ícones
        readonly property QtObject weight: QtObject {
            readonly property int normal: Font.Normal
            readonly property int bold: Font.Bold
        }
        readonly property QtObject size: QtObject {
            readonly property int small: 10
            readonly property int normal: 12
            readonly property int large: 14
            readonly property int icon: 16   // PAR, igual a bar.itemHeight (24): (24-16)/2 = 4px exatos de cada lado
        }
    }

    // Spacing
    readonly property QtObject spacing: QtObject {
        readonly property int xs: 2
        readonly property int sm: 4
        readonly property int md: 8
        readonly property int lg: 12
        readonly property int xl: 16
    }

    // Corner Radius
    readonly property QtObject radius: QtObject {
        readonly property int sm: 4
        readonly property int md: 8
        readonly property int lg: 12
        readonly property int full: 9999 // pílula / círculo
    }

    // Animation 
    readonly property QtObject anim: QtObject {
        readonly property int fast: 120
        readonly property int normal: 200
        readonly property int slow: 350
    }

    // Bar
    readonly property QtObject bar: QtObject {
        readonly property int height: 30
        readonly property int radius: 12        // cantos de baixo da barra
        readonly property int padding: 8        // distância das pontas da tela
        readonly property int itemHeight: 24    // altura de cápsulas e botões
    }
}
