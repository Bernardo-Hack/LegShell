import Quickshell
import QtQuick

// Base de uma seção do launcher (Apps, Clipboard, ...).
//
// Pra criar uma seção nova:
//   1. crie launcher/providers/MinhaSecao.qml começando com "Provider { ... }"
//   2. preencha key (identificador fixo), name/icon e sobrescreva search() e activate()
//   3. adicione na lista "providers" em services/Launcher.qml
//      (a 1ª da lista vira a aba 2 / Super+2, a 2ª vira a aba 3...; a aba 1 é o All)
//
// Scope (e não QtObject) porque o provedor pode ter filhos: FileView, Process...
Scope {
    // Identificador interno, fixo (ex.: "clipboard"). É por ele que atalhos e IPC
    // acham a seção, então você pode renomear "name" e reordenar à vontade.
    property string key

    property string name   // nome que aparece na aba
    property string icon   // ícone Lucide da aba

    // Quantos itens aparecem no modo "Tudo" (no filtro da seção, aparecem todos)
    property int maxInAll: 5

    // Painel de prévia (opcional). O componente recebe "property var entry"
    // com o item selecionado.
    property Component preview: null

    // Dica das teclas pra esta seção (aparece no rodapé)
    property string hint: "⏎ open"

    // Devolve a lista de itens que combinam com a busca. Cada item é um objeto:
    //   { key, title, subtitle?, icon? (Lucide), iconSource? (imagem), ...extras }
    // "key" precisa ser único e estável: é como a lista sabe que é "o mesmo" item.
    function search(query: string): var { return []; }

    // O que acontece no Enter. alt = Shift segurado.
    function activate(item, alt: bool) {}

    // Shift+Delete. Devolve false se a seção não permite apagar.
    function remove(item): bool { return false; }

    // Utilitário pra busca: minúsculo e sem acentos ("Configurações" → "configuracoes")
    function normalize(text: string): string {
        return (text ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
    }
}
