import QtQuick
import QtQuick.Layouts
import qs.theme

// "Pílula" com fundo que agrupa itens lado a lado.
//
//   Capsule {
//       Icon { name: "cpu" }
//       Text { text: "42%" }
//   }
Rectangle {
    id: root

    // Tudo que você coloca dentro do Capsule vai pra dentro do RowLayout.
    default property alias content: row.data
    property alias spacing: row.spacing
    property int padding: Theme.spacing.md

    // O tamanho vem do conteúdo + padding dos lados.
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: Theme.bar.itemHeight

    radius: height / 2
    color: Theme.colors.surfaceVariant

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacing.sm
    }
}
