pragma Singleton

import Quickshell
import QtQuick

// Translations. The Portuguese text IS the key:
//
//     text: I18n.t("Desligada")                 → "Desligada" / "Off"
//     text: I18n.t("Ativa até %1", "06:30")     → "Ativa até 06:30" / "On until 06:30"
//
// So the code stays readable in Portuguese, and a text missing from the
// dictionary simply shows up in Portuguese (nothing breaks).
// t() reads Preferences.language, so every binding that calls it updates by
// itself when the language changes.
//
// New language = one entry in "languages" + one dictionary like "en" below.
Singleton {
    id: root

    readonly property var languages: [
        { code: "pt", name: "Português (Brasil)" },
        { code: "en", name: "English" }
    ]

    readonly property string language: Preferences.language

    // Locale for dates ("quarta-feira" / "Wednesday") — Qt.locale(I18n.locale)
    readonly property string locale: language === "en" ? "en_US" : "pt_BR"

    function t(text, a1, a2, a3): string {
        let out = language === "en" ? (en[text] ?? text) : text;
        const args = [a1, a2, a3];
        for (let i = 0; i < args.length; i++)
            if (args[i] !== undefined) out = out.replace(`%${i + 1}`, args[i]);
        return out;
    }

    // ===== English =====
    readonly property var en: ({
        // --- Launcher ---
        "Todos": "All",
        "Buscar…": "Search…",
        "Buscar em %1…": "Search in %1…",
        "Nada encontrado": "Nothing found",
        "⇧←→ seções": "⇧←→ sections",
        "esc sair": "esc exit",
        "⏎ abrir": "⏎ open",
        "⏎ abrir   ⌦ dispensar   ⇧⌦ dispensar todas": "⏎ open   ⌦ dismiss   ⇧⌦ dismiss all",
        "⇧⌦ de novo para apagar TUDO desta seção (esc cancela)": "⇧⌦ again to delete EVERYTHING in this section (esc cancels)",
        "→ entrar na página": "→ enter the page",
        "↑↓ controle   ←→ ajustar   ⏎ usar   esc voltar": "↑↓ control   ←→ adjust   ⏎ use   esc back",
        "Apps": "Apps",
        "Clipboard": "Clipboard",
        "Notificações": "Notifications",
        "Hardware": "Hardware",
        "Configurações": "Settings",

        // --- Apps / Clipboard / Notifications ---
        "Imagem": "Image",

        // Emojis
        "⏎ colar   ⇧⏎ copiar": "⏎ paste   ⇧⏎ copy",
        "Pessoas": "People",
        "Animais": "Animals",
        "Natureza": "Nature",
        "Comida": "Food",
        "Atividades": "Activities",
        "Viagem e lugares": "Travel & places",
        "Objetos": "Objects",
        "Símbolos": "Symbols",
        "Bandeiras": "Flags",

        // Settings → Font
        "Fonte": "Font",
        "Vale para a barra e os painéis. Os ícones não mudam.": "Applies to the bar and panels. Icons don't change.",
        "%1 fontes instaladas": "%1 installed fonts",
        "padrão": "default",
        "Tamanho": "Size",
        "Pequeno": "Small",
        "Grande": "Large",

        "Nenhuma notificação": "No notifications",
        "Notificação": "Notification",
        "Não perturbe ativado: só notificações críticas aparecem.": "Do not disturb is on: only critical notifications show up.",
        "agora": "now",
        "%1 min": "%1 min",
        "%1 h": "%1 h",
        "%1 caractere": "%1 character",
        "%1 caracteres": "%1 characters",
        "%1 linha": "%1 line",
        "%1 linhas": "%1 lines",
        "Limpar histórico": "Clear history",
        "Clique de novo para apagar tudo": "Click again to delete everything",

        // --- Hardware: categories ---
        "Áudio": "Audio",
        "Brilho": "Brightness",
        "Rede": "Network",
        "Bluetooth": "Bluetooth",
        "Nenhum dispositivo": "No devices",
        "mudo": "muted",
        "Nenhum monitor com DDC/CI": "No DDC/CI monitor",
        "Desconectado": "Disconnected",
        "Conectado": "Connected",
        "Cabo": "Cable",
        "Nenhum adaptador": "No adapter",
        "Desligado": "Off",
        "Ligado": "On",
        "Ligado · %1 conectado": "On · %1 connected",
        "Ligado · %1 conectados": "On · %1 connected",

        // --- Hardware: audio ---
        "Saída": "Output",
        "Entrada": "Input",
        "em uso": "in use",
        "Usar": "Use",

        // --- Hardware: display ---
        "lendo…": "reading…",
        "Nenhum monitor respondeu ao DDC/CI. Ele precisa estar ligado no menu do monitor, e o ddcutil instalado.":
            "No monitor answered over DDC/CI. It must be enabled in the monitor's menu, and ddcutil installed.",
        "Luz noturna": "Night light",
        "Temperatura": "Temperature",
        "quente ← → frio": "warm ← → cold",
        "Começa às": "Starts at",
        "Termina às": "Ends at",
        "Desligada": "Off",
        "Ligada": "On",
        "Automática": "Automatic",
        "Automática · ativa até %1": "Automatic · on until %1",
        "Automática · começa às %1": "Automatic · starts at %1",
        "⏎ próximo modo": "⏎ next mode",

        // --- Hardware: power ---
        "Energia": "Power",
        "Perfil de energia": "Power profile",
        "Sem uso": "When idle",
        "Bloquear após": "Lock after",
        "Desligar as telas após": "Turn screens off after",
        "Suspender após": "Suspend after",
        "Manter acordado": "Keep awake",
        "Manter acordado ignora os tempos acima até você desligar (ou reiniciar o shell).": "Keep awake ignores the times above until you turn it off (or restart the shell).",
        "Manter acordado (clique para desligar)": "Keeping awake (click to turn off)",
        "Nunca": "Never",
        "Posição": "Position",
        "Barra": "Bar",
        "Indicador de volume/brilho": "Volume/brightness indicator",
        "Em cima": "Top",
        "Embaixo": "Bottom",
        "No meio da tela": "Middle of the screen",
        "Em cima à esquerda": "Top left",
        "Em cima no centro": "Top center",
        "Em cima à direita": "Top right",
        "Embaixo à esquerda": "Bottom left",
        "Embaixo no centro": "Bottom center",
        "Embaixo à direita": "Bottom right",
        "Personalizado…": "Custom…",
        "Personalizado (%1, %2)": "Custom (%1, %2)",
        "Exemplo de notificação": "Sample notification",
        "Arraste para onde ela deve aparecer": "Drag it where it should show up",
        "arraste · ←↑↓→ 1 px (⇧ 10) · ⇧ ao arrastar: sem ímã": "drag · ←↑↓→ 1 px (⇧ 10) · ⇧ while dragging: no snapping",
        "Centralizar": "Center",
        "Posição do launcher": "Launcher position",
        "Tamanho e posição…": "Size and position…",
        "⏎ ajustar": "⏎ adjust",
        "(padrão)": "(default)",
        "Em cima, no centro": "Top center",
        "No centro da tela": "Center of the screen",
        "L": "W",
        "A": "H",
        "Tamanho padrão": "Default size",
        "Calculadora": "Calculator",
        "⏎ copiar   ⇧⏎ colar": "⏎ copy   ⇧⏎ paste",
        "Atalhos": "Shortcuts",
        "lidos do binds.lua do Hyprland": "read from Hyprland's binds.lua",
        "arraste · bordas: tamanho · linha do meio: lista · ←↑↓→ mover, Alt+←↑↓→ tamanho (⇧ 10)": "drag · edges: size · middle line: list · ←↑↓→ move, Alt+←↑↓→ size (⇧ 10)",
        "Lista %": "List %",
        "lista": "list",
        "prévia": "preview",
        "Idioma e hora": "Language & time",
        "Data e hora": "Date & time",
        "Acertar o relógio": "Set the clock",
        "Automático": "Automatic",
        "Manual": "Manual",
        "Região": "Region",
        "Fuso horário": "Time zone",
        "Relógio da placa-mãe": "Motherboard clock",
        "Hora local": "Local time",
        "Hora local só se o Windows estiver instalado no mesmo computador (ele usa a hora local; o Linux, UTC). Mudar pede a senha de administrador.": "Local time only if Windows is installed on the same computer (it uses local time; Linux, UTC). Changing it asks for the admin password.",
        "acerto automático desligado": "automatic time off",
        "sincronizado pela internet": "synced over the internet",
        "aguardando a sincronização": "waiting to sync",
        "Não foi possível mudar: %1": "Couldn't change it: %1",
        "Arquivos": "Files",
        "Ajustar": "Set",
        "⏎ editar · DD/MM/AAAA hh:mm, ou só hh:mm (hoje)": "⏎ edit · YYYY-MM-DD hh:mm, or just hh:mm (today)",
        "Data ou hora inválida": "Invalid date or time",
        "Relógio": "Clock",
        "Timer": "Timer",
        "Cronômetro": "Stopwatch",
        "Iniciar": "Start",
        "Pausar": "Pause",
        "Continuar": "Resume",
        "Zerar": "Reset",
        "Volta": "Lap",
        "Volta %1": "Lap %1",
        "pausado": "paused",
        "1 min": "1 min",
        "%1 terminou": "%1 is up",
        "Hoje": "Today",
        "Clima": "Weather",
        "Clima: escolha a cidade em Configurações → Clima": "Weather: pick the city in Settings → Weather",
        "Clima indisponível (%1)": "Weather unavailable (%1)",
        "Carregando o clima…": "Loading the weather…",
        "Sensação %1 · %2": "Feels like %1 · %2",
        "sem conexão": "no connection",
        "resposta inválida": "invalid response",
        "Céu limpo": "Clear sky",
        "Parcialmente nublado": "Partly cloudy",
        "Nublado": "Overcast",
        "Neblina": "Fog",
        "Garoa": "Drizzle",
        "Chuva": "Rain",
        "Neve": "Snow",
        "Pancadas de chuva": "Rain showers",
        "Tempestade": "Thunderstorm",
        "nenhuma cidade": "no city",
        "A previsão aparece no painel do relógio (clique no relógio da barra). Vem do Open-Meteo: gratuito, sem conta; só o nome buscado e as coordenadas da cidade saem do computador.": "The forecast shows in the clock panel (click the bar's clock). It comes from Open-Meteo: free, no account; only the name searched and the city's coordinates leave the computer.",
        "Cidade": "City",
        "Buscar": "Search",
        "nome da cidade": "city name",
        "⏎ editar · ⏎ de novo busca": "⏎ edit · ⏎ again searches",
        "Buscando…": "Searching…",
        "Nenhuma cidade encontrada": "No city found",
        "⏎ remover": "⏎ remove",
        "Unidade": "Unit",
        "Digite o nome da cidade": "Type the city's name",
        "Buscar…   / arquivos   ? atalhos   > comando": "Search…   / files   ? shortcuts   > command",
        "Sistema": "System",
        "Colar": "Paste",
        "Volume dos apps": "App volume",
        "fixado": "pinned",
        "Cores": "Colors",
        "Comandos": "Commands",
        "⏎ rodar   ⇧⏎ terminal ↔ fundo   ⌦ esquecer": "⏎ run   ⇧⏎ terminal ↔ background   ⌦ forget",
        "sem terminal": "no terminal",
        "no terminal": "in a terminal",
        "recente": "recent",
        "Fixar": "Pin",
        "Desafixar": "Unpin",
        "⏎ copiar   ⇧⏎ colar   ^P fixar   ⌦ apagar": "⏎ copy   ⇧⏎ paste   ^P pin   ⌦ delete",
        "⏎ copiar   ⇧⏎ colar   ^P desafixar": "⏎ copy   ⇧⏎ paste   ^P unpin",
        "Claro durante": "Light during",
        "O dia (sol)": "The day (sun)",
        "Horário fixo": "Fixed hours",
        "Hoje em %1: claro das %2 às %3 (nascer e pôr do sol, calculados aqui, sem internet).": "Today in %1: light from %2 to %3 (sunrise and sunset, computed here, no internet).",
        "Escolha a cidade em Configurações → Clima para seguir o sol; até lá vale o horário fixo.": "Pick the city in Settings → Weather to follow the sun; until then the fixed hours apply.",
        "Claro a partir de": "Light from",
        "Escuro a partir de": "Dark from",
        "←→ volume   ⏎ mudo": "←→ volume   ⏎ mute",
        "Por cima do volume da saída: 100% = o volume do sistema": "On top of the output's volume: 100% = the system volume",
        "⏎ abrir   ⇧⏎ abrir a pasta": "⏎ open   ⇧⏎ open the folder",
        "Salvar": "Save",
        "Perfil": "Profile",
        "Economia": "Power saver",
        "Equilibrado": "Balanced",
        "Desempenho": "Performance",
        "O desempenho está sendo reduzido: temperatura alta.": "Performance is being reduced: high temperature.",
        "O desempenho está sendo reduzido: notebook no colo.": "Performance is being reduced: laptop on a lap.",
        "%1 está pedindo o perfil %2": "%1 is asking for the %2 profile",
        "Bateria": "Battery",
        "carregando": "charging",
        "carregada": "fully charged",
        "na bateria": "on battery",
        "cheia em %1": "full in %1",
        "%1 restantes": "%1 left",
        "%1 h %2 min": "%1 h %2 min",

        // --- Hardware: network ---
        "Download": "Download",
        "Upload": "Upload",
        "Interface": "Interface",
        "Endereço IP": "IP address",
        "Velocidade do link": "Link speed",
        "Internet": "Internet",
        "limitada": "limited",
        "ok": "ok",
        "Conexões": "Connections",
        "Cabo · %1": "Cable · %1",
        "Wi-Fi": "Wi-Fi",
        "Bloqueado (botão/rfkill)": "Blocked (switch/rfkill)",
        "Redes Wi-Fi": "Wi-Fi networks",
        "Salva": "Saved",
        "Aberta": "Open",
        "Protegida": "Secured",
        "⏎ abrir nmtui": "⏎ open nmtui",
        "⏎ desligar": "⏎ turn off",
        "⏎ ligar": "⏎ turn on",
        "⏎ desconectar   ⌦ esquecer": "⏎ disconnect   ⌦ forget",
        "⏎ conectar   ⌦ esquecer": "⏎ connect   ⌦ forget",
        "⏎ conectar": "⏎ connect",

        // --- Hardware: bluetooth ---
        "Nenhum adaptador Bluetooth encontrado. Se o computador tiver um, o serviço precisa estar ativo: systemctl enable --now bluetooth":
            "No Bluetooth adapter found. If the computer has one, the service must be running: systemctl enable --now bluetooth",
        "Bloqueado (rfkill)": "Blocked (rfkill)",
        "Procurando…": "Searching…",
        "Procurar dispositivos": "Search for devices",
        "Dispositivos novos aparecem abaixo": "New devices show up below",
        "Para parear um dispositivo novo": "To pair a new device",
        "⏎ parar": "⏎ stop",
        "⏎ procurar": "⏎ search",
        "Dispositivos": "Devices",
        "Pareando…": "Pairing…",
        "Conectando…": "Connecting…",
        "Desconectando…": "Disconnecting…",
        "Pareado": "Paired",
        "Novo": "New",
        "bateria %1%": "battery %1%",
        "⏎ parear": "⏎ pair",

        // --- Configurações ---
        "Tema": "Theme",
        "Wallpaper": "Wallpaper",
        "Idioma": "Language",
        "Aparência": "Appearance",
        "Fonte das cores": "Color source",
        "Paleta": "Palette",
        "Modo": "Mode",
        "Escuro": "Dark",
        "Claro": "Light",
        "Estilo do matugen": "matugen style",
        "Paletas": "Palettes",
        "Cores geradas do wallpaper": "Colors from the wallpaper",
        "Cores da paleta %1": "Colors from the %1 palette",
        "Gerando cores…": "Generating colors…",
        "⏎ usar esta paleta": "⏎ use this palette",
        "⏎ usar este wallpaper": "⏎ use this wallpaper",
        "Pasta": "Folder",
        "Imagens": "Images",
        "Nenhuma imagem encontrada em %1": "No images found in %1",
        "%1 imagens": "%1 images",
        "Cantos arredondados": "Rounded corners",
        "Cantos": "Corners",
        "%1 px": "%1 px",
        "Reto": "Square",
        "Padrão": "Default",
        "Bem redondo": "Very round",
        "⇧←→ escolher": "⇧←→ choose",
        "Transparência": "Transparency",
        "Sólido": "Solid",
        "Vale para a barra, o launcher, o menu de sessão, o OSD e as notificações. Textos e ícones continuam sólidos.":
            "Applies to the bar, launcher, session menu, OSD and notifications. Text and icons stay solid.",

        // --- Session menu ---
        "Bloquear": "Lock",
        "Sair": "Log out",
        "Suspender": "Suspend",
        "Reiniciar": "Reboot",
        "Desligar": "Shut down",
        "Em %1…": "In %1…",
        "Cancelar": "Cancel",

        // --- Media ---
        "Mídia": "Media",
        "⏎ tocar/pausar   ←→ 10 s   ⇧↑↓ faixa": "⏎ play/pause   ←→ 10 s   ⇧↑↓ track",
        "tocando": "playing",
        "parado": "stopped",
        "Nada tocando": "Nothing playing",

        // --- Polkit (admin password prompt) ---
        "Autenticação necessária": "Authentication required",
        "Autenticar": "Authenticate",

        // --- Lock screen ---
        "Senha": "Password",
        "Verificando…": "Checking…",
        "Senha incorreta": "Wrong password",
        "Senha correta": "Correct password",
        "Muitas tentativas. Espere um pouco.": "Too many attempts. Wait a little.",
        "Erro ao verificar a senha": "Couldn't check the password",
        "Erro no login: %1": "Login error: %1",
        "Pré-visualização do bloqueio": "Lock screen preview",
        "Pré-visualização: a senha é verificada, mas nada fica bloqueado. Esc fecha.": "Preview: the password is checked, but nothing is locked. Esc closes.",

        // --- Screenshot ---
        "Print copiado": "Screenshot copied",
        "arraste: área   clique: janela   ⏎ tela inteira   ⇧ só copiar   esc cancelar":
            "drag: area   click: window   ⏎ whole screen   ⇧ copy only   esc cancel",

        // --- OSD ---
        "Microfone mudo": "Microphone muted",
        "Microfone ativo": "Microphone on",
        "Mudo": "Muted",
        "Tocando": "Playing",
        "Pausado": "Paused",
        "Parado": "Stopped",
        "Caps Lock ativado": "Caps Lock on",
        "Caps Lock desativado": "Caps Lock off",
        "Num Lock ativado": "Num Lock on",
        "Num Lock desativado": "Num Lock off",

        // --- Bar ---
        "Sem conexão": "No connection",
        "Microfone": "Microphone",
        "Volume": "Volume"
    })
}
