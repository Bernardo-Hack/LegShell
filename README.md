# LegShell: instalação num computador novo

A **LegShell**: barra, launcher, notificações, OSD, prints, bloqueio de tela, **tela de login**,
agente de senha (polkit) e as cores dos outros apps, feitos em
[Quickshell](https://quickshell.org) para **Hyprland** — junto com uma config do Hyprland (em Lua) pronta para eles. Pode substituir o Noctalia por completo (seção 4.10).

Testado com: **CachyOS/Arch**, **Hyprland 0.57.2 (config em Lua)**, **Quickshell 0.3.2**.

### Prints

|                                                                                       |                                                                              |
| ------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| ![Launcher: Apps](docs/screenshots/launcher-apps.webp)                                | ![Launcher: Emojis](docs/screenshots/launcher-emoji.webp)                    |
| **Launcher**: abas no topo, lista à esquerda, prévia à direita (`Super+D`) | **Emojis** (`Super+.`)                                               |
| ![Launcher: Hardware](docs/screenshots/launcher-hardware.webp)                        | ![Launcher: Configurações](docs/screenshots/launcher-settings.webp)        |
| **Hardware**: áudio, brilho, rede, Bluetooth, energia (`Super+X`)            | **Configurações**: aparência, tema, wallpaper, idioma (`Super+Z`) |
| ![Launcher: Mídia](docs/screenshots/launcher-media.webp)                             | ![Trocar de janela](docs/screenshots/switcher.webp)                          |
| **Mídia**, com o visualizador (`Super+A`)                                    | **Trocar de janela** em volta do cursor (`Super+Tab`)                |
| ![Menu de sessão](docs/screenshots/session.webp)                                     | ![OSD de volume](docs/screenshots/osd.webp)                                  |
| **Menu de sessão** (`Super+Alt+C`)                                           | **OSD** de volume, com o dispositivo                                   |
| ![Tela de bloqueio](docs/screenshots/lock.webp)                                       | ![Tela de login](docs/screenshots/greeter.webp)                              |
| **Tela de bloqueio** (`Super+L`)                                              | **Tela de login** (greetd): sessão e botões de energia               |

(Os prints ficam em `docs/screenshots/`.)

### Estrutura do repositório

```
legshell/                   clonado em ~/.local/share/legshell
  shell/                    a shell (QML)        → link em ~/.config/quickshell/legshell
  hypr/
    hyprland.lua            entrada da config     → link em ~/.config/hypr/hyprland.lua
    legshell/*.lua          padrões da LegShell   → link em ~/.config/hypr/legshell
    user/*.lua              modelos: copiados UMA vez para ~/.config/hypr/user (seus)
  greeter/                  tela de login (greetd): install.sh, update.sh
  systemd/                  legshell.service (qs -c legshell), cliphist-images.service
  tools/  docs/
```

A config do Hyprland carrega `user/variables.lua`, depois todos os
`legshell/*` e por fim os seus `user/*` (que podem mudar qualquer coisa). Os
`legshell/*` são atualizados junto com a LegShell: não edite, sobrescreva em
`user/`. Um arquivo de `user/` que não existe é pulado.

---

## 1. Pacotes

### Obrigatórios

```sh
sudo pacman -S --needed quickshell hyprland uwsm xdg-desktop-portal-hyprland \
    pipewire pipewire-pulse wireplumber networkmanager polkit \
    wl-clipboard cliphist kitty pavucontrol fd libnotify \
    noto-fonts noto-fonts-emoji ttf-fantasque-nerd \
    power-profiles-daemon upower ddcutil hyprsunset bluez bluez-utils \
    hypridle cava swash matugen adw-gtk-theme qt6ct qt6-imageformats
```

| Pacote                                              | Pra quê                                                                                                                          |
| --------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| `quickshell`                                      | a shell em si (comando `qs`)                                                                                                    |
| `hyprland` (≥ 0.57, config **em Lua**)     | workspaces, janela ativa, submap do launcher, colar automático (`hyprctl eval`)                                                |
| `uwsm`                                            | a sessão; o launcher abre os apps com `uwsm app --` (igual aos atalhos do Hyprland)                                            |
| `xdg-desktop-portal-hyprland`                     | portal do Hyprland (compartilhar tela, seletor de arquivos dos apps)                                                              |
| `pipewire` + `pipewire-pulse` + `wireplumber` | volume, mute do microfone, OSD de volume, áudio na seção Hardware; o `pipewire-pulse` é o que o `pavucontrol` usa         |
| `networkmanager`                                  | indicador de rede, seção Rede (e o `nmtui` do clique)                                                                         |
| `polkit`                                          | agente de senha de administrador (a janela de senha da shell)                                                                     |
| `wl-clipboard` + `cliphist`                     | histórico do clipboard (gravado pelo `cliphist.service`, seção 3.1) e o "copiar" dos prints/emojis                           |
| `kitty`                                           | apps de terminal do launcher, `nmtui` da rede                                                                                   |
| `pavucontrol`                                     | clique direito no volume                                                                                                          |
| `noto-fonts`                                      | fonte do texto (`Noto Sans Mono`)                                                                                               |
| `noto-fonts-emoji`                                | emojis (aba Emojis, notificações, títulos de janela)                                                                           |
| `ttf-fantasque-nerd`                              | fonte mono (`FantasqueSansM Nerd Font`)                                                                                         |
| `fd`                                              | busca de arquivos do launcher (`/`)                                                                                             |
| `libnotify`                                       | `notify-send` (o fim do timer, testar notificações)                                                                           |
| `power-profiles-daemon`                           | perfil de energia (Economia / Equilibrado / Desempenho) em Sistema → Hardware → Energia                                         |
| `upower`                                          | bateria (notebooks) em Sistema → Hardware → Energia                                                                             |
| `ddcutil`                                         | brilho dos monitores externos em Sistema → Hardware → Brilho (o pacote já instala a regra de udev que libera o `/dev/i2c-*`) |
| `hyprsunset`                                      | luz noturna em Sistema → Hardware → Brilho                                                                                      |
| `bluez` + `bluez-utils`                         | Bluetooth em Sistema → Hardware (depois: `systemctl enable --now bluetooth`)                                                   |
| `hypridle`                                        | bloquear / desligar as telas / suspender sem uso (seção 3.1)                                                                    |
| `cava`                                            | barras do visualizador na aba Mídia                                                                                              |
| `swash`                                           | editor onde os prints abrem. Vem do repositório do **CachyOS**; no Arch puro, do AUR                                       |
| `matugen`                                         | cores geradas a partir do wallpaper e o estilo do matugen (Sistema → Aparência; "Tema e cores" na seção 6)                    |
| `adw-gtk-theme` + `qt6ct`                       | os apps GTK/Qt seguirem as cores do tema (seção 6)                                                                              |
| `qt6-imageformats`                                | wallpapers em `.webp`                                                                                                           |

A shell **não verifica** se esses pacotes estão instalados: ela conta com eles.
Faltando um, o recurso dele simplesmente não funciona (sem aviso na tela).

**Não precisa instalar:** a fonte de ícones **Lucide** já vem dentro da pasta
(`assets/fonts/lucide.ttf`). As bibliotecas Qt que a shell usa (`qt6-svg`,
`qt6-wayland`...) vêm como dependência do `quickshell`.

### Opcionais

| Pacote                 | Pra quê                                                                                                                                                                                                         |
| ---------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `greetd` + `rsync` | tela de login (seção 6). A shell vê **uma vez, ao iniciar**, se ela está instalada (`/var/lib/qs-greeter`) para mandar o tema pra lá; depois de instalar, reinicie (o `install.sh` já pede isso) |
| `python` + `npm`   | só pra atualizar o Lucide (seção 9)                                                                                                                                                                           |

```sh
sudo pacman -S --needed greetd rsync
```

O cursor da tela de login é o `Bibata-Modern-Ice` (vem do AUR:
`bibata-cursor-theme-bin`), se ele estiver em `~/.local/share/icons` ou
`~/.icons`; sem ele, fica o cursor padrão.

---

## 2. Copiar a pasta

A pasta está no repositório **privado** `Bernardo-Hack/quickshell` no GitHub:

```sh
gh auth login            # se ainda não estiver logado (repositório privado)
gh repo clone Bernardo-Hack/quickshell ~/.local/share/legshell
```

(Sem git: copie a pasta inteira pra `~/.local/share/legshell/` com `rsync`, pendrive...) Depois, os links da seção "Estrutura do repositório".

- **Não copie** o `.qmlls.ini`: é um link que o próprio Quickshell gera
  (aponta pra `/run/user/...` e seria um link quebrado na outra máquina).
  O `.gitignore` já deixa ele de fora.

---

## 3. Hyprland

A LegShell já traz isto pronto em `hypr/legshell/` (veja "Estrutura do repositório"); esta seção explica cada parte, para quem prefere integrar na própria config.

### 3.1 Iniciar a shell: serviço do systemd (recomendado)

A shell roda como **serviço de usuário do systemd**, não pelo autostart do Hyprland.
Uma cópia do serviço está em `systemd/legshell.service` no repositório:

```sh
mkdir -p ~/.config/systemd/user
cp ~/.local/share/legshell/systemd/legshell.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now legshell.service
```

Por que systemd:

- **`Restart=on-failure`**: se a shell travar/crashar, volta sozinha em 1s
  (e, ao voltar, tira o Hyprland do submap do launcher se ele tiver ficado preso).
- **`PartOf=graphical-session.target`**: sobe com a sessão gráfica e para no logout.
- Logs no journal: `journalctl --user -u legshell -f`.
- `systemctl --user restart legshell` pra reiniciar.

> **Requisito**: a sessão precisa ativar o `graphical-session.target`. Com o
> Hyprland iniciado pelo **uwsm** (entrada "Hyprland (uwsm-managed)" no login),
> isso já acontece. Sem uwsm, use o autostart do Hyprland:
> `hl.exec_cmd("qs")` dentro do `hl.on("hyprland.start", ...)` em `autostart.lua`.
>
> **Não use os dois** ao mesmo tempo (seriam duas barras).

**Histórico do clipboard**: quem grava é o serviço que vem no pacote do `cliphist`
(fora da shell, então o histórico continua sendo gravado mesmo com a shell
parada ou reiniciando). A shell só lê:

```sh
systemctl --user enable --now cliphist.service
```

E um segundo observador, **só para imagens** (`systemd/cliphist-images.service`).
Sem ele, imagens copiadas de apps GTK (o swash, visualizadores de imagem…) não
entram no histórico: eles oferecem a imagem também como um "texto" falso
(`text/ico`, só uma quebra de linha), que é o que o `cliphist.service` pega.

```sh
cp ~/.local/share/legshell/systemd/cliphist-images.service ~/.config/systemd/user/
systemctl --user enable --now cliphist-images.service
```

**Sem uso (bloquear, desligar as telas, suspender)**: quem conta o tempo é o
`hypridle` (serviço que vem no pacote). A shell **escreve** o config dele
(`~/.config/hypr/hypridle.conf`, a partir dos tempos em Sistema → Hardware → Energia) e o
reinicia quando eles mudam. Não edite esse arquivo à mão: é sobrescrito.

```sh
systemctl --user enable --now hypridle.service
```

> **Detalhe do systemd**: tudo que a shell inicia fica no grupo de processos
> dela, e morre junto se o serviço reiniciar. Por isso os apps são abertos com
> `uwsm app -- ...` (cada um vira sua própria unidade), e o `wl-copy` do
> clipboard roda com `systemd-run --user --scope` (mais leve, ~3ms). Se criar um
> botão que abre um programa, use `uwsm app --` também.

### 3.2 Atalhos e o submap do launcher (obrigatório)

Em `binds.lua`. Cada aba do launcher tem uma tecla: abre o launcher nela; com
ele aberto, troca pra ela (ou fecha, se já está nela). O **submap** é necessário:
enquanto o launcher está aberto, a shell coloca o Hyprland nele, e lá só existem
essas teclas — o resto do teclado chega no launcher em vez de virar atalho.

```lua
-- Abas do launcher (usadas aqui E no submap). As mesmas teclas aparecem
-- escritas nas abas ("shortcut" de cada provider): mantenha iguais.
local launcherTabs = {
    { mainMod .. " + Space", "all" },
    { mainMod .. " + D",     "apps" },
    { mainMod .. " + V",     "clipboard" },
    { mainMod .. " + period", "emoji" },
    { mainMod .. " + N",     "notifications" },
    { mainMod .. " + X",     "hardware" },
    { mainMod .. " + Z",     "settings" },
    { mainMod .. " + A",     "media" },
}
for _, tab in ipairs(launcherTabs) do
    hl.bind(tab[1], hl.dsp.exec_cmd("qs -c legshell ipc call launcher toggleSection " .. tab[2]))
end

-- Trocar de janela
hl.bind(mainMod .. " + Tab",         hl.dsp.exec_cmd("qs -c legshell ipc call windows next"))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.exec_cmd("qs -c legshell ipc call windows previous"))

-- Print (área / janela / tela)
hl.bind("Print", hl.dsp.exec_cmd("qs -c legshell ipc call screenshot region"))

-- Bloquear a tela
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("qs -c legshell ipc call lock lock"))

-- Menu de sessão
hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd("qs -c legshell ipc call session toggle"))

-- Submap do launcher (deixe no FIM do arquivo, depois de launcherTabs)
hl.define_submap("qs-launcher", function()
    hl.bind(mainMod .. " + Escape", hl.dsp.submap("reset")) -- saída de emergência
    for _, tab in ipairs(launcherTabs) do
        hl.bind(tab[1], hl.dsp.exec_cmd("qs -c legshell ipc call launcher toggleSection " .. tab[2]))
    end
end)
```

> **O nome `qs-launcher` precisa ser exatamente esse**: é o que
> `services/Launcher.qml` ativa/desativa via `hyprctl eval`.

Atalhos extras que dá pra criar (todos via `qs -c legshell ipc call ...`, veja a seção 7),
por exemplo as teclas de volume e mídia:

```lua
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("qs -c legshell ipc call volume up"),   { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("qs -c legshell ipc call volume down"), { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("qs -c legshell ipc call volume toggleMute"), { locked = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("qs -c legshell ipc call mic toggleMute"),    { locked = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("qs -c legshell ipc call media toggle"),   { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("qs -c legshell ipc call media next"),     { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("qs -c legshell ipc call media previous"), { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("qs -c legshell ipc call brightness up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs -c legshell ipc call brightness down"), { locked = true, repeating = true })
```

E Caps Lock / Num Lock: a tecla continua indo pros apps (`non_consuming`); isso
só avisa a shell pra ler os LEDs na hora (OSD de Caps/Num Lock e o aviso nos
campos de senha). Sem essas linhas eles ainda funcionam, mas com até 2 s de
atraso:

```lua
local lockKeyOpts = { locked = true, non_consuming = true, ignore_mods = true, submap_universal = true }
hl.bind("Caps_Lock", hl.dsp.exec_cmd("qs -c legshell ipc call keyboard refresh"), lockKeyOpts)
hl.bind("Num_Lock",  hl.dsp.exec_cmd("qs -c legshell ipc call keyboard refresh"), lockKeyOpts)
```

### 3.3 Blur atrás da barra e dos painéis (opcional)

Com transparência (Configurações → Aparência), o que está atrás aparece nítido.
Pra desfocar, adicione ao `windowrules.lua` do Hyprland:

```lua
hl.layer_rule({
  name = "quickshell",
  match = { namespace = "^(quickshell|qs-(launcher|session|osd|notifications))$" },
  ignore_alpha = 0.28,   -- não desfoca o escurecido do launcher (alpha 0.25)
  blur = true,
  blur_popups = true,
})
```

A **força** do desfoque é a global do Hyprland (`decoration.blur.size` /
`passes`); com `size = 1` quase não se nota. Depois de editar, `hyprctl reload`.

---

## 4. Instalação do zero, passo a passo

Do Hyprland já instalado até a shell completa, na ordem. Cada passo aponta para
a seção com os detalhes. **Vindo do Noctalia** (o "Hyprland + Noctalia" do
CachyOS)? Faça também o passo 4.10, depois deste resto.

### 4.1 Antes de começar

- **Arch** com **Hyprland ≥ 0.57 com a config em Lua**, em
  `~/.config/hypr/` no formato da LegShell (`hyprland.lua` + `legshell/` + `user/`).
- Entrar no Hyprland **pelo uwsm** (sessão "Hyprland (uwsm-managed)"): é o que
  sobe a shell pelo systemd (seção 3.1).
- **Nenhuma outra barra ou shell** rodando junto (waybar, Noctalia, dunst,
  mako…): só um programa por vez pode ser o servidor de notificações, o agente
  de polkit e o "watcher" da bandeja.

### 4.2 Pacotes

O comando de **Obrigatórios** da seção 1. A tela de login (`greetd` + `rsync`)
é opcional: só se for fazer o passo 4.7.

### 4.3 Baixar a shell

Para `~/.local/share/legshell`, como na seção 2.

### 4.4 Serviços

A shell e o que roda ao lado dela (detalhes na seção 3.1):

```sh
mkdir -p ~/.config/systemd/user
cp ~/.local/share/legshell/systemd/legshell.service \
   ~/.local/share/legshell/systemd/cliphist-images.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now legshell.service cliphist.service \
    cliphist-images.service hypridle.service
```

E os do sistema, para o Bluetooth e o perfil de energia (no CachyOS podem já
estar ligados; ligar de novo não faz mal):

```sh
sudo systemctl enable --now bluetooth.service power-profiles-daemon.service
```

A barra já deve aparecer. Se não, veja `qs log` (seção 5).

### 4.5 Hyprland: atalhos, submap e blur

1. Em `binds.lua`: as teclas do launcher, o **submap `qs-launcher`**
   (obrigatório), trocar de janela, print, bloqueio, menu de sessão, volume,
   mídia, brilho e Caps/Num Lock (seção 3.2).
2. Opcional: o blur atrás da barra e dos painéis, em `windowrules.lua`
   (seção 3.3).
3. `hyprctl reload`.

### 4.6 Cores dos outros apps

Aponte GTK, kitty, alacritty, btop e qt6ct para os arquivos `quickshell.*` que a
shell gera: a tabela de "Cores dos outros apps" (seção 6). Escolha a paleta, ou
as cores do wallpaper, em Sistema → Aparência (`Super+Z`).

### 4.7 Tela de login (opcional)

Teste, instale e ative, como em "Tela de login (greetd)" na seção 6, e
**reinicie o PC**. Se ela não abrir, o mesmo texto explica como voltar à
anterior pelo terminal (`Ctrl+Alt+F2`). A shell vê **uma vez, ao iniciar**, se
ela está instalada (para mandar o tema pra lá); por isso, reinicie depois de
instalar.

### 4.8 GPU NVIDIA

PCs **só com NVIDIA** precisam de duas variáveis na sessão. Veja que GPUs o
PC tem:

```sh
ls -d /sys/module/nvidia /sys/module/i915 /sys/module/amdgpu 2>/dev/null
```

- Aparece **só** `/sys/module/nvidia`: passe as variáveis pra sessão, no fim de
  `~/.config/uwsm/env` (o uwsm lê esse arquivo antes de abrir o Hyprland):
  ```sh
  export GBM_BACKEND=nvidia-drm
  export EGL_PLATFORM=wayland
  ```

  A tela de login desta shell já define as duas sozinha nesses PCs
  (`greeter/session.sh`).
- Aparece `i915` ou `amdgpu` (Intel/AMD, com ou sem NVIDIA junto): **não faça
  nada**.

### 4.9 Conferir

Os comandos e o checklist da seção 5.

### 4.10 Vindo do Noctalia

Esta shell faz tudo o que o Noctalia fazia, então **não rode os dois juntos**.
Na ordem: a shell nova funcionando primeiro (passos 4.2 a 4.9), o Noctalia
removido por último. Assim você nunca fica sem barra, sem tela de login ou
sem sessão.

1. **Pare o Noctalia.** Em `~/.config/hypr/config/autostart.lua`, apague a linha
   `hl.exec_cmd("noctalia")`. Troque os atalhos que ainda chamam o Noctalia
   (`noctalia msg ...`) pelos da seção 3.2; este comando não deve mostrar nada:

   ```sh
   grep -n "noctalia" ~/.config/hypr/config/*.lua
   ```

   Feche o Noctalia e suba esta shell:

   ```sh
   pkill -x noctalia; systemctl --user restart legshell
   hyprctl reload
   ```
2. **Cores dos apps.** No passo 4.6, troque `noctalia.*` por `quickshell.*` nos
   includes. No Dolphin, em `~/.config/dolphinrc`, troque
   `ColorScheme=noctalia` por `ColorScheme=quickshell`.
3. **Tela de login.** Faça o passo 4.7 e só siga depois de entrar por ela: o
   `noctalia-greeter` é a reserva até lá.
4. **GPU NVIDIA.** O pacote `cachyos-hypr-noctalia` define as variáveis do
   passo 4.8 em `/etc/profile.d/Hyprland.sh`, que vai embora com ele. Num PC só
   com NVIDIA, faça o passo 4.8 **antes** de remover os pacotes.
5. **Remova os pacotes.** O `cachyos-hypr-noctalia` instalou **como
   dependência** coisas que continuam em uso: a tela de login (`greetd`), a
   sessão (`uwsm`), o portal do Hyprland, o brilho (`ddcutil`), os prints
   (`swash`), o `qt6ct`, a calculadora... Um `pacman -Rns` direto levaria tudo
   isso junto. Por isso, primeiro marque o que fica como instalado de propósito:

   ```sh
   sudo pacman -D --asexplicit greetd greetd-agreety uwsm xdg-desktop-portal-hyprland \
       swash grim slurp ddcutil brightnessctl qt6ct wl-clipboard xorg-xhost \
       gnome-keyring adw-gtk-theme nwg-look kde-cli-tools hyprpicker \
       gnome-calculator gnome-text-editor qview cachyos-alacritty-config
   ```

   Depois remova (o `pacman` mostra a lista antes de confirmar: devem ser só os
   três pacotes abaixo mais o `wlroots0.20` e o `libliftoff`, do greeter antigo):

   ```sh
   sudo pacman -Rns noctalia cachyos-hypr-noctalia noctalia-greeter
   ```

   O `greetd` continua funcionando: o `greetd-agreety` também cumpre a
   dependência que o `noctalia-greeter` cumpria.
6. **Arquivos que sobram.** Configurações, estado e temas do Noctalia, que nada
   usa mais (guarde um backup antes, se quiser):

   ```sh
   rm -rf ~/.config/noctalia ~/.local/state/noctalia ~/.cache/noctalia
   rm -f ~/.config/gtk-3.0/noctalia*.css ~/.config/gtk-4.0/noctalia*.css \
         ~/.config/qt5ct/colors/noctalia.conf ~/.config/qt6ct/colors/noctalia.conf \
         ~/.local/share/color-schemes/noctalia.colors \
         ~/.config/kitty/themes/noctalia.conf ~/.config/alacritty/themes/noctalia.toml \
         ~/.config/btop/themes/noctalia.theme
   ```

   E no Hyprland, em `~/.config/hypr/config/windowrules.lua`, apague a regra de
   janela `noctalia.Noctalia` e a `hl.layer_rule` chamada `noctalia`. Depois,
   `hyprctl reload`.

---

## 5. Primeiro início e conferência

```sh
systemctl --user status quickshell   # deve estar "active (running)"
qs log                  # erros e avisos (WARN/ERROR)
journalctl --user -u legshell -b   # histórico do serviço (crashes, reinícios)
qs ipc show             # deve listar: launcher, notifications, session
notify-send "Teste" "Olá"   # deve aparecer um popup no canto inferior esquerdo (o padrão)
systemctl --user status cliphist   # deve estar "active (running)"
cliphist list           # depois de copiar algo, deve listar o histórico
```

Checklist rápido:

- [ ] Barra aparece em todos os monitores
- [ ] `Super+Space` abre e fecha o launcher; `Super+D` / `V` / `N` / `X` / `Z` / `A` trocam de aba
- [ ] Popup de notificação aparece; o sino da barra mostra a contagem
- [ ] Mudar o volume mostra o OSD
- [ ] Copiar um texto e ver no launcher (seção Clipboard)

---

## 6. Como usar

### Barra

Passe o mouse sobre qualquer item para ver uma **dica flutuante** (logo abaixo dele, ou acima com a barra embaixo): o uso de processador/placa de vídeo/memória, o título inteiro da janela, a data por extenso, o timer/cronômetro rodando, a música e o tempo dela, quantas notificações, a conexão e o IP, o volume e a saída de som, os apps usando microfone/câmera/tela, o nome de cada ícone da bandeja e cada área de trabalho com quantas janelas tem. Ela aparece depois de meio segundo; passando para o item vizinho, troca na hora. Some enquanto um painel da barra (calendário, relógio, menu da bandeja) está aberto.

| Item                                            | Clique                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           | Clique direito                                                                                                         | Outros                                                                                                                                                                                                                                               |
| ----------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| CPU / GPU / RAM (início)                       |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |                                                                                                                        | fica vermelho quando passa do limite                                                                                                                                                                                                                 |
| Workspaces                                      | vai pro workspace                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |                                                                                                                        | rolar = próximo/anterior                                                                                                                                                                                                                            |
| Janela ativa                                    |                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |                                                                                                                        | título comprido rola com o mouse em cima                                                                                                                                                                                                            |
| Data · ícone do launcher · relógio (centro) | a data abre o **calendário** do mês (`‹`/`›`, a roda do mouse ou `←`/`→` trocam o mês; clicar no nome do mês ou `Home` volta pra hoje; `Esc` fecha); o ícone abre/fecha o launcher; o relógio abre um painel com três páginas (`Tab` ou `1`/`2`/`3`): **Relógio** (analógico, a hora, a data por extenso, o fuso e o **clima** da cidade escolhida em Configurações → Clima: agora + 3 dias, do Open-Meteo, atualizado ao abrir, no máximo a cada 15 min), **Timer** (atalhos de 1 a 60 min, `−`/`+` ou `↑/↓`/a roda = ±1 min, um anel que esvazia; no fim uma notificação crítica, que aparece até no Não perturbe, e o som de alarme) e **Cronômetro** (com voltas). `Espaço` inicia/pausa, `r` zera, `l` marca volta. Timer e cronômetro seguem rodando com o painel fechado e aparecem no relógio da barra (e sobrevivem a um reload da shell). `Esc` ou um clique fora fecha |                                                                                                                        |                                                                                                                                                                                                                                                      |
| Privacidade                                     | o microfone abre o `pavucontrol` na aba Gravação                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |                                                                                                                        | ícones **vermelhos** só enquanto o **microfone**, a **câmera** ou um **compartilhamento de tela** estão em uso, com o nome do app quando dá pra saber (câmera aberta direto, como no Discord/Chrome, aparece sem nome) |
| Mídia                                          | play/pause                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | próxima                                                                                                               | a capa vira um **disco** que gira enquanto toca (pausado, para onde está), com a borda se preenchendo conforme a música avança; o **nome** e o tempo ficam na dica flutuante; clique do meio = anterior; rolar = avança (cima) / volta (baixo) 5 s; `Shift`+rolar = próxima / anterior; some sem player aberto                                                                                |
| Bandeja                                         | abre o app                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | menu do app, no estilo do shell (submenus abrem no lugar, com "‹" pra voltar; ↑↓ ⏎ → ← esc; listas longas rolam) | clique do meio = ação secundária; rolar = repassa pro app                                                                                                                                                                                         |
| Café                                           | desliga o "Manter acordado"                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |                                                                                                                        | só aparece enquanto ele está ligado (o PC não bloqueia, não apaga as telas nem suspende sozinho)                                                                                                                                                 |
| Sino                                            | abre a seção Notificações                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    | liga/desliga o Não perturbe                                                                                           | número = notificações no histórico                                                                                                                                                                                                               |
| Rede                                            | abre o `nmtui` no kitty                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |                                                                                                                        | vermelho = sem conexão                                                                                                                                                                                                                              |
| Volume                                          | mudo                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             | abre o `pavucontrol`                                                                                                 | rolar = ±5%                                                                                                                                                                                                                                         |
| Energia (fim)                                   | abre o menu de sessão                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |                                                                                                                        |                                                                                                                                                                                                                                                      |

### Launcher (`Super+Space`)

Digitar busca em todas as seções ao mesmo tempo (**All**). São 6 abas:
**Todos**, **Apps**, **Colar** (Clipboard + Emojis), **Mídia** (players + volume
dos apps), **Notificações** e **Sistema** (Hardware + Configurações). Numa aba dividida, cada
parte tem um título na lista. **Atalhos**, **Arquivos** e a **Calculadora** não
têm aba: aparecem na busca do Todos, e um prefixo busca só num deles, com todos
os resultados: `/relatorio` = só arquivos (até 50), `?volume` = só atalhos (`?`
sozinho lista todos).

**Comandos rápidos**: `>` na frente roda um comando. `>htop` abre num terminal
(kitty, que fica aberto depois que o comando termina); `>!notify-send oi` roda
sem terminal, em segundo plano. `⇧⏎` troca (terminal ↔ fundo). `>` sozinho lista
os últimos 30 comandos para repetir; `⌦` tira um da lista. Só aparece com o `>`,
nunca misturado numa busca normal.

| Tecla                                                                   | Faz                                                                                                                                                                                                                                                                                                                                                          |
| ----------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `Super+Space` / `D` / `V` / `.` / `A` / `N` / `X` / `Z` | Todos / Apps / Colar no Clipboard / Colar nos Emojis / Mídia / Notificações / Sistema no Hardware / Sistema nas Configurações — a tecla está escrita em cada aba (no topo; as divididas mostram a da 1ª parte). Numa aba dividida, a tecla leva o cursor para a sua parte (com o launcher já aberto na aba também). Já na aba (e na parte), fecha |
| `Shift+←` / `Shift+→`                                             | seção (aba) anterior/próxima                                                                                                                                                                                                                                                                                                                              |
| `↑` / `↓`, `Tab` / `Shift+Tab`, `Ctrl+K` / `Ctrl+J`       | move o cursor (na lista, ou na página — veja abaixo)                                                                                                                                                                                                                                                                                                       |
| `Enter`                                                               | ação do item (tabela abaixo)                                                                                                                                                                                                                                                                                                                               |
| `Shift+Enter`                                                         | ação alternativa (tabela abaixo)                                                                                                                                                                                                                                                                                                                           |
| `→` / `←`                                                         | nas seções Hardware e Configurações: entra na página da categoria / volta para a lista (veja abaixo)                                                                                                                                                                                                                                                    |
| `Delete`                                                              | apaga o item (clipboard), dispensa (notificação) ou esquece (rede Wi-Fi / Bluetooth). Com o cursor no meio do texto digitado, apaga a letra à frente                                                                                                                                                                                                      |
| `Shift+Delete` **duas vezes** (em até 3 s)                     | apaga **tudo** da seção: todo o histórico do clipboard (menos os **fixados**) / todas as notificações. Na 1ª vez o rodapé avisa em vermelho; `Esc` cancela                                                                                                                                                                              |
| `Ctrl+P`                                                              | Clipboard: **fixa** o item (ou desafixa um fixado). Os fixados ficam no topo de Colar, com um alfinete, guardados à parte (`~/.local/state/quickshell/.../pins/`): nem o "apagar tudo" nem o limite do cliphist os apagam. `⌦` num fixado desafixa; a prévia tem o botão **Fixar** / **Desafixar**                                 |
| `Esc`                                                                 | com o cursor na página, volta para a lista; senão limpa a busca; com a busca vazia, fecha                                                                                                                                                                                                                                                                  |
| `Super+Space`                                                         | fecha                                                                                                                                                                                                                                                                                                                                                        |

| Seção                    | `Enter`                                                                                                       | `Shift+Enter`                                                           |
| -------------------------- | --------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------- |
| Apps                       | abre o app (os mais usados sobem na lista)                                                                      | (igual ao Enter)                                                          |
| Clipboard                  | **só copia**                                                                                             | copia **e cola** na janela de antes (`Ctrl+Shift+V` em terminais) |
| Emojis                     | **cola** o emoji na janela de antes                                                                       | só copia                                                                 |
| Notificações             | abre (ação padrão do app) e dispensa                                                                         | (igual ao Enter)                                                          |
| Mídia                     | tocar/pausar; **o launcher continua aberto**                                                              | próxima faixa                                                            |
| Hardware / Configurações | na lista: entra na página; na página: usa o controle do cursor (abaixo); **o launcher continua aberto** | Hardware, áudio: muda/desmuta; Configurações, opções: volta uma      |
| Atalhos                    | nada (é consulta; o launcher continua aberto)                                                                  |                                                                           |
| Arquivos                   | abre com o app padrão                                                                                          | abre a pasta onde ele está                                               |
| Calculadora                | copia o resultado                                                                                               | cola o resultado na janela de antes                                       |

**Calculadora**: digitar uma conta em **Todos** mostra o resultado no topo (sem
aba própria): `12*7+3`, `2^10`, `1,5 + 2`, `7 x 8`, `10 ÷ 4`, `15% de 80`,
`100 + 10%` (soma 10% de 100), `sqrt(2)` / `raiz 9`, `sin cos tan log ln abs`,
`pi`, `2(3+1)`. O resultado sai no formato do idioma (`1.234,5`); o que é
copiado não tem separador de milhar (`1234,5`). Também **converte unidades**
(sem internet): `10 km em mi`, `30 °C to F`, `2 GB em MB`, `1 GiB em MB`,
`90 min em h`, `1,5 kg in lb`, `100 km/h em mph`, `1 acre em m2` — comprimento,
massa, tempo, dados, velocidade, volume, área e temperatura (`em`, `in`, `to`
ou `para`; resultado com até 4 casas).

**Arquivos**: arquivos e pastas da pasta pessoal pelo nome (com o `fd`, a partir
de 2 letras; várias palavras = nessa ordem no nome). Os ocultos (`~/.config`...)
e o que um `.gitignore` deixa de fora não aparecem. Em **Todos** mostra os 3
melhores; com `/` na frente (`/relatorio`), só arquivos, até 50. A prévia mostra a
imagem (se for uma), a pasta, o tamanho e a data.

**Atalhos**: os atalhos do Hyprland, lidos de `~/.config/hypr/legshell/binds.lua` e `~/.config/hypr/user/binds.lua`
(e os nomes do `variables.lua`), com o que cada um faz e o grupo do comentário
acima dele no arquivo. Buscar por tecla (`super tab`), ação (`volume`) ou grupo;
em Todos aparecem os 3 melhores, com `?` na frente todos (`?` sozinho = a lista
inteira). Muda sozinho quando o arquivo muda. (O `hyprctl binds` não serve: com a config
em Lua ele não diz o que cada atalho executa.)

Na seção Clipboard, o botão **Limpar histórico** (no rodapé da prévia) apaga tudo;
como não tem volta, ele pede um segundo clique em até 3 segundos.

Existe **um cursor só**: ele está na lista **ou** num controle da página, nunca
nos dois (o item da lista cuja página tem o cursor fica com o nome colorido).
O mouse move o mesmo cursor: passar por cima de um item ou de um controle leva o
cursor até ele. Ao abrir o launcher, o **ponteiro do mouse fica escondido** (e
não mexe no cursor) até você mexer o mouse.

O mouse também funciona: clicar num item = `Enter`, `Shift`+clique = `Shift+Enter`,
clicar fora fecha. Na seção Notificações, a prévia tem os botões **Não perturbe**
e **Limpar tudo**, além dos botões de ação do app.

#### Sistema → Hardware (`Super+X`)

Ajustes rápidos de hardware, como o painel do Noctalia. **À esquerda**, as
categorias (Áudio, Brilho, Rede, Bluetooth, Energia); **à direita**, a página da categoria
com todos os controles dela. No **All** a seção só aparece quando você digita
(ex.: "volume", "brilho", "cabo", "fone", ou o nome de um dispositivo).

| Tecla                        | Faz                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `↑` / `↓`              | na lista: escolhe a categoria; na página: escolhe o controle (fica destacado), na ordem de leitura (nos que ficam lado a lado, o da esquerda e depois o da direita)                                                                                                                                                                                                                                                          |
| `→` ou `Enter`          | entra na página da categoria (o cursor vai para o controle)                                                                                                                                                                                                                                                                                                                                                                  |
| `←` / `→` (na página) | numa **escolha** (botões como Paleta / Wallpaper, Escuro / Claro, os blocos do perfil de energia): move o **cursor de opção** (um contorno claro), **sem aplicar** — passando da borda, segue para a escolha ao lado. Num slider / horário: ajusta direto (volume ±5%, brilho ±10%…). Num select ou num controle que não ajusta (e na 1ª opção sem nada à esquerda), `←` volta para a lista |
| `Esc` (na página)         | volta para a lista                                                                                                                                                                                                                                                                                                                                                                                                            |
| `Enter` (na página)       | usa o controle; numa escolha, **aplica a opção do cursor**; num select, abre a lista; **o launcher continua aberto**                                                                                                                                                                                                                                                                                            |
| `Shift+Enter`              | dispositivo de áudio: muda/desmuta                                                                                                                                                                                                                                                                                                                                                                                           |
| `Delete`                   | esquece a rede Wi-Fi / o dispositivo Bluetooth                                                                                                                                                                                                                                                                                                                                                                                |

| Página             | O que tem                                                                                                                                                                                                                                                                                                                                                                                                                              | `Enter` no controle                                                                                                                               |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Áudio**    | **todas** as saídas e entradas, cada uma com slider e mudo; a padrão marcada "em uso". (O volume de cada app fica na aba **Mídia**)                                                                                                                                                                                                                                                                                     | passa a ser a padrão (ou botão **Usar**)                                                                                                    |
| **Brilho**    | um slider por monitor + botões 0/25/50/75/100%; **luz noturna**: modo, temperatura e horário                                                                                                                                                                                                                                                                                                                                   | luz noturna: Desligada → Ligada → Automática                                                                                                     |
| **Rede**      | download/upload ao vivo, gráfico de 60 s, IP, velocidade do link; conexões                                                                                                                                                                                                                                                                                                                                                           | Cabo: abre o `nmtui`. Wi-Fi (se houver placa): liga/desliga, conecta/desconecta; rede nova protegida abre o `nmtui-connect` pra digitar a senha |
| **Bluetooth** | ligar/desligar, procurar, dispositivos pareados (e os novos, durante a busca)                                                                                                                                                                                                                                                                                                                                                          | liga/desliga; conecta/desconecta; novo = pareia (e marca como confiável)                                                                           |
| **Energia**   | perfil de energia (Economia / Equilibrado / Desempenho, do `power-profiles-daemon`), avisos quando o desempenho é reduzido (temperatura) ou um app segura um perfil; em notebook, a bateria (%, carregando, tempo restante); **Sem uso**: bloquear após / desligar as telas após / suspender após (Nunca ou minutos) e **Manter acordado** (ignora esses tempos até desligar ou reiniciar a shell; não fica salvo) | próximo perfil / próxima opção (`←/→` também)                                                                                              |

Tudo também funciona com o mouse: clicar numa linha a seleciona, os sliders
arrastam (ou rolam com a roda), e há botões de lixeira pra esquecer.

**Luz noturna** (via `hyprsunset`): deixa a tela mais quente. **Ligada** = sempre;
**Automática** = só no horário (padrão 18:30 → 06:30, pode passar da meia-noite;
`←/→` ou `−`/`+` mudam de 15 em 15 min). A temperatura vai de 2500 K (bem
quente) a 6000 K (quase normal), `←/→` muda 250 K. Fica salva em
`~/.local/state/quickshell/by-shell/<hash>/nightlight.json`.

A busca de dispositivos Bluetooth e de redes Wi-Fi só roda **enquanto o launcher
está aberto**. O brilho vai pelo cabo de vídeo (DDC/CI), então o monitor leva um
instante pra aplicar.

#### Sistema → Configurações (`Super+Z`)

As configurações **da própria shell** (a seção Hardware é a do computador).
Mesmo funcionamento: categorias à esquerda, página à direita, mesmas teclas.

| Página                 | O que tem                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | `Enter` no controle                                                                                               |
| ----------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| **Aparência**    | **Cores**: fonte das cores (Paleta / Wallpaper), modo (Escuro / Claro / **Automático**: claro de dia e escuro de noite — **O dia (sol)**: do nascer ao pôr do sol da cidade do Clima, calculados na própria shell, sem internet; sem cidade, ou **Horário fixo**: "Claro a partir de" / "Escuro a partir de", `−/+` ou `←/→` de 15 em 15 min; escolher Escuro ou Claro à mão desliga o automático), **estilo do matugen** (só com Wallpaper: um select — `⏎` ou clique abre a lista dos 9 estilos, cada um com as cores que daria ao wallpaper atual, fundo + 3 de destaque como nas paletas, e o botão mostra as do estilo em uso; geradas ao abrir a página, ~1 s na primeira vez, e guardadas em cache por wallpaper). Depois, **cantos arredondados**: slider de 0 a 24 px + Reto / Padrão (12) / Bem redondo, com amostras. Tudo segue: barra, launcher, botões, pílulas (em 0 fica tudo reto). **Transparência** do fundo da barra, launcher, menu de sessão, OSD e notificações: de 0% (sólido) a 70%, com atalhos Sólido / 15 / 30 / 50%. No fim, a lista das **paletas** com amostras de cor                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | opções: próxima (`←/→` também); cantos ±2 px e transparência ±5% com `←/→`; paleta: passa a usar ela |
| **Barra**        | cada monitor tem a **sua própria** barra. **Monitor**: com mais de um, **Editando** escolhe o monitor que a página edita (pelo nome da saída, `DP-3`, `HDMI-A-1`; o em foco aparece como "(atual)") — tudo abaixo vale só para ele: **Barra neste monitor** liga/desliga a barra (`⏎` ou clique), **Posição** em cima ou embaixo (embaixo, o calendário, o relógio e o menu da bandeja abrem para cima). **Widgets**: as três seções (Esquerda, Centro, Direita) com os widgets em ordem, como fichas — **arraste** uma para mudar a ordem ou levá-la para outra seção (uma linha mostra onde ela vai cair); **clique** (ou `⏎`) liga/desliga (desligado fica apagado, e nem é criado na barra). Pelo teclado: `⇧⏎` pega a ficha, `←/→` movem (passando da ponta, vai para a seção vizinha), `↑/↓` trocam de seção, `⏎` solta. Ícones pequenos lado a lado (manter acordado, notificações, rede, volume) dividem uma cápsula. **Restaurar a ordem padrão** aparece quando a ordem foi mudada; **Usar estes widgets nos outros monitores** copia a ordem e os ligados/desligados. Um monitor novo começa com a barra padrão: Esquerda: uso do sistema, áreas de trabalho, janela ativa · Centro: data, launcher, relógio · Direita: privacidade, mídia, bandeja, manter acordado, notificações, rede, volume, energia. Também por IPC: `qs -c legshell ipc call preferences setBarShown DP-3 false`, `setBarPosition DP-3 bottom`, `setBarWidget DP-3 tray false`, `moveBarWidget DP-3 clock left 0`, `resetBarLayout DP-3` (`setPosition bar bottom` muda o padrão dos monitores sem posição própria) | opções: `⏎` aplica; nas fichas, `⏎` liga/desliga e `⇧⏎` pega/solta |
| **Posição**     | onde ficam os painéis, cada um num select (`⏎` abre a lista): **notificações** em um dos cantos ou no centro da borda de cima/de baixo (entram pelo lado mais perto); **indicador de volume/brilho** (OSD) em cima, no meio ou embaixo. Notificações e OSD têm também **Personalizado…**: abre o editor por cima do monitor, com uma prévia do painel para **arrastar** (gruda no centro e nas bordas; `⇧` arrastando = sem ímã; clicar na tela leva a prévia até lá) e uma **toolbar flutuante** com **X/Y** (em px a partir do canto superior esquerdo do monitor; `↑/↓` no campo = ±1, `⇧` ±10), Centralizar, Cancelar e Salvar. No editor: `←↑↓→` move 1 px (`⇧` 10), `⏎` salva, `esc` cancela. Se não couber (monitor menor, várias notificações), o painel é empurrado para dentro da tela. **Launcher**: tamanho **fixo** (não cresce nem encolhe com o conteúdo; a lista e a prévia rolam por dentro) e posição no centro, em cima ou personalizada. **Tamanho e posição…** abre o mesmo editor com a prévia do launcher, que também se **redimensiona** pelas bordas direita/de baixo e pelo canto (ou `Alt+←↑↓→`), com campos **L/A** na toolbar e **Tamanho padrão**. A **linha entre a lista e a prévia** também se arrasta (ou o campo **Lista %**): quanto da largura fica com a lista, de 25% a 75% (padrão 40%; o **Tamanho padrão** volta a ela também). Deixado centralizado, fica salvo como "no centro" (continua centralizado em outro monitor) | — (`←/→`: opção anterior/próxima)                                                                           |
| **Wallpaper**     | as imagens da pasta (padrão `/usr/share/wallpapers`, até 3 níveis), com miniatura                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | usa a imagem (se as cores vêm do wallpaper, acompanham)                                                            |
| **Fonte**         | o **tamanho** do texto (slider de 10 a 16 px + Pequeno / Padrão (12) / Grande: a barra, as linhas e abas do launcher e os botões crescem junto) e a **fonte** do texto da barra e dos painéis: o padrão (`Noto Sans Mono`) e as fontes instaladas, cada uma escrita nela mesma. Ficam de fora as variantes do Noto para outras escritas e as fontes só de ícones. Os ícones (Lucide) não mudam                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 | usa a fonte (`←/→` no tamanho: ±1 px)                                                                          |
| **Clima**         | a cidade do clima do painel do relógio: **Buscar** (`⏎` edita o campo, `⏎` de novo busca no Open-Meteo) lista as cidades com esse nome (estado e país), `⏎` escolhe; a escolhida aparece embaixo (`⏎` remove). **Unidade**: °C / °F. Só o nome buscado e as coordenadas da cidade saem do computador; não precisa de conta nem chave                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | usa a opção                                                                                                       |
| **Aplicativos**   | **Terminal**: um select com Automático (o `$TERMINAL`, senão o primeiro instalado) e os terminais instalados; usado pelos apps de terminal, pelo `nmtui` (Wi-Fi) e pelos comandos `>`. Diz também se os apps abrem pelo `uwsm` | `⏎` abre a lista |
| **Idioma e hora** | **Idioma**: Português (Brasil) / English (sem escolha salva, segue o idioma do sistema, `$LANG`), a interface inteira troca na hora. **Data e hora** (o relógio do computador, pelo `timedatectl`): a hora e o fuso atuais e se sincronizou; **Acertar o relógio** automático (pela internet, NTP) ou manual (no manual aparece **Ajustar**: um campo, `⏎` edita, `DD/MM/AAAA hh:mm` ou só `hh:mm` = hoje, `⏎` aplica); **Região** + **Fuso horário** (dois selects: a região escolhe as cidades da lista); **Relógio da placa-mãe** em UTC ou hora local (hora local só com o Windows no mesmo PC). Essas mudanças pedem a senha de administrador (o diálogo do polkit, que toma o teclado do launcher enquanto aberto); por isso `←/→` não mexe nelas, só `⏎` ou o clique                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | usa o idioma / a opção                                                                                            |

Ficam salvas em `~/.local/state/quickshell/by-shell/<hash>/preferences.json`
(idioma, cantos, transparência, fonte e tamanho, pasta de wallpapers) e `theme.json` (cores e wallpaper).

**Animações:** usam a **mesma curva de velocidade das janelas do Hyprland**. O
tema pergunta ao Hyprland (`hyprctl animations -j`) qual curva bezier a animação
`global` usa e aplica em todas as animações da shell (é a mesma curva: o
`Easing.BezierSpline` do QML usa os mesmos dois pontos de controle). Mudou a curva
(em `hypr/legshell/animations.lua`, ou na sua em `user/`), a shell acompanha ao
recarregar o Hyprland. Curvas `spring` não têm equivalente exato: vale a bezier.
O log diz qual está em uso (`journalctl --user -u legshell | grep "animation curve"`).
Pra código novo: `Anim` / `ColorAnim` (em `components/`) no lugar de
`NumberAnimation` / `ColorAnimation`.

**Abrir e fechar painéis** (launcher, menu de sessão, alternador de janelas,
OSD, polkit, menus): todos **abrem** igual, pelo `components/PanelEnter.qml`
(aparecem crescendo de 97% enquanto esmaecem). Os valores ficam em `Theme.anim`
(`theme/Theme.qml`): `enterScale` e `enter` (duração); os menus usam `fast`. Pra
**fechar**, a janela simplesmente some e o **Hyprland** faz o fade da camada (com
o blur junto), com a velocidade da `global` do `animations.lua` (3 = 300 ms). A
shell lê essa velocidade em `Theme.anim.exit`, usada onde ela mesma precisa
desenhar a saída: uma notificação que sai enquanto outras continuam na tela.

**Peças para reaproveitar** (em código novo, use estas em vez de repetir):

- Pastas: `components/` só tem peças usadas por **mais de uma** parte da shell
  (barra, launcher, painéis). As que só a barra usa ficam em `bar/`:
  `bar/parts/` (`BarItem`, `Capsule`, `BarTip`, `MarqueeText`) e `bar/popups/`
  (`BarPopup`, `CalendarPopup`, `ClockPopup`); os widgets em `bar/widgets/`.
  Uma subpasta nova vira um módulo (`qs.bar.parts`) e só funciona importada
  (`import qs.bar.parts`) em algum arquivo.
- `components/AnchoredPopup.qml`: cartão preso a um item (âncora, clique fora
  fecha, animação de entrada, teclas). Em cima dela: `bar/popups/BarPopup.qml`
  (painéis da barra: calendário, relógio — o cartão anima de tamanho) e
  `PopupMenu` (menus).
- `bar/parts/Capsule.qml` com `clickable: true` + `onClicked`: cápsula da barra
  que muda de cor no hover. `bar/parts/BarTip.qml`: dica flutuante de um item
  da barra (o estado fica em `services/Tooltip.qml`).
- `config/JsonStore.qml`: arquivo de estado/configuração em JSON (salva uma vez
  por mudança, ignora a própria escrita, cria o arquivo na 1ª vez).
- `config/TimeUtil.js`: `pad2`, `formatMinutes`, `stepMinutes`, `inRange`,
  `utcOffset`, `duration`, `capitalize`.
- `Time.date` (muda a cada segundo, só para o que mostra segundos), `Time.minute`
  e `Time.minutes` (minutos desde a meia-noite) para hh:mm, datas, "há X min" e
  horários — e para leituras periódicas, `Connections { target: Time }` em vez
  de um `Timer` próprio.
- `Screens.focused`: o monitor em foco. `Theme.panels`: tamanhos e margens dos
  painéis que o editor de posição também usa.
- Página do launcher: cada tipo de linha é um arquivo em `launcher/rows/`
  (`RowHeader` = ícone + título, `LevelControl` = slider + %), registrado no
  fim do `launcher/PagePreview.qml`.

**Traduções:** o texto em português é a própria chave (`I18n.t("Desligada")`), e
o inglês fica em `config/I18n.qml`. Um texto que faltar no dicionário só aparece
em português. Idioma novo = uma entrada em `languages` + um dicionário igual ao `en`.

#### Mídia (`Super+A`)

À esquerda, os players abertos (Spotify, Firefox, mpv… tudo que fala MPRIS), com
a capa e a faixa; à direita, o que está tocando: capa, título / artista / álbum,
**progresso** (arraste pra ir a outro ponto), botões aleatório / anterior /
tocar-pausar / próxima / repetir (desligado → lista → faixa), um **visualizador**
(barras do espectro, graves à esquerda e agudos à direita) e o volume do próprio
player, quando ele tem.

Na lista, abaixo dos players, **Volume dos apps**: cada app tocando som agora
(Spotify, Firefox, Discord, um jogo… sendo player ou não), com o ícone e o volume.
Selecionado, `←/→` muda ±5% e `⏎` muda/desmuta; a prévia mostra um slider grande
e o mudo. É por cima do volume da saída (100% = o volume do sistema). `Super+A`
com o cursor ali fecha o launcher, como nos players.

O visualizador usa o `cava` (`assets/cava.conf`: 48 barras, 60 fps, entrada do
PipeWire). Ele só roda **com a aba Mídia aberta e algo tocando**; pausou, trocou
de aba ou fechou o launcher, o cava para.

| Tecla                       | Faz                           |
| --------------------------- | ----------------------------- |
| `Enter` / `Shift+Enter` | tocar-pausar / próxima faixa |
| `←` / `→`             | volta / avança 10 s          |
| `Shift+↑` / `Shift+↓` | faixa anterior / próxima     |

### Menu de sessão (botão de energia ou `Super+Alt+C`)

| Tecla                                       | Faz                                            |
| ------------------------------------------- | ---------------------------------------------- |
| `1` … `5`                              | Bloquear, Sair, Suspender, Reiniciar, Desligar |
| `←` / `→` (ou `H` / `L`, `Tab`) | navega                                         |
| `Enter` / `Space`                       | confirma                                       |
| `Esc`                                     | cancela a contagem; sem contagem, fecha        |

**Suspender**, **Reiniciar** e **Desligar** esperam 3s com uma barra de progresso.
Escolher a mesma ação de novo (ou `Esc`) cancela.

### Notificações

- **Popups** aparecem no canto inferior esquerdo do monitor com foco (outro lugar:
  Configurações → Posição) e somem em
  ~5s (ou no tempo que o app pedir). Com o **mouse em cima**, o tempo pausa.
- **Clicar** no popup executa a ação padrão do app (ex.: abrir a conversa). Os
  botões de ação do app aparecem embaixo do texto.
- **Críticas** (ex.: bateria acabando) não somem sozinhas.
- **Não perturbe**: só as críticas viram popup. As outras vão direto pro
  histórico (o sino e a seção Notificações).
- Na **seção Notificações** do launcher, um botão acima da lista **agrupa** o
  histórico; cada clique (ou `Ctrl+G`) passa para o próximo modo: Nenhum →
  **Horário** (de 15 em 15 min até 1 h, de hora em hora até 6 h, depois hoje, ontem, esta semana, mais antigas) → **App**
  (um grupo por aplicativo, o mais recente primeiro). A escolha fica salva.
  Na aba Todos, sem grupos: as 3 mais recentes.

### OSD

Aparece embaixo, no centro da tela com foco (ou em cima / no meio: Configurações →
Posição), quando o **volume**, o **mudo do
microfone**, o **Caps Lock** ou o **Num Lock** mudam, e com a **mídia**: tocar
(▶ Tocando), pausar (⏸ Pausado), parar (⏹ Parado) e troca de música (o nome da
música, com o artista em cima). O volume mostra também o nome do dispositivo.

### Trocar de janela (`Super+Tab`)

Mostra **todas as janelas** (de todos os workspaces, inclusive os especiais)
**em círculo em volta do cursor**: o ícone do app com o título embaixo, da usada
mais recentemente (no topo) seguindo no sentido horário. No centro, sob o cursor,
o título completo e o workspace da selecionada. Já começa na janela **anterior**.
Perto da borda da tela, o círculo é empurrado pra caber.

| Tecla                                                     | Faz                                             |
| --------------------------------------------------------- | ----------------------------------------------- |
| `Super+Tab` (segurando `Super`, cada `Tab` avança) | abre / próxima janela                          |
| `Super+Shift+Tab`                                       | janela anterior                                 |
| mover o mouse na direção de um ícone                   | seleciona ele (como um menu radial)             |
| soltar o `Super`, `Enter` ou clicar                   | vai pra janela (troca de workspace se precisar) |
| `Esc` / botão direito                                  | cancela                                         |

Pra ir até a janela, a shell usa o foco do próprio Hyprland
(`hl.dsp.focus({ window = "address:…" })`), logo depois do seletor fechar.

### Bloquear a tela (`Super+L`)

Tela de bloqueio da própria shell, pelo protocolo de bloqueio do Wayland
(`ext-session-lock`): o Hyprland não mostra nada além dela até desbloquear. Em
cada monitor: o wallpaper desfocado e escurecido, a hora, a data, o usuário e o
campo de senha (o que é digitado vale pra todos os monitores). A senha é
conferida pelo **PAM** (`/etc/pam.d/login`, a mesma do login no terminal).
`Enter` confere, `Esc` limpa o campo. Avisa senha errada e Caps Lock ligado.

Ela **surge** esmaecendo por cima do desktop e, com a senha certa, **some**
esmaecendo (revelando as janelas) antes de liberar o bloqueio. Pra isso o
Hyprland precisa continuar desenhando o desktop por baixo do bloqueio:

```lua
-- misc.lua
misc = { session_lock_xray = true }
```

Enquanto está bloqueada nada aparece, porque a tela de bloqueio é opaca. Sem essa
opção, a transição esmaece pra preto.

**Antes de confiar nela, teste a sua senha na pré-visualização:**
`qs -c legshell ipc call lock preview` abre a mesma tela numa janela comum, **sem bloquear**:
a senha é conferida de verdade (dá "Senha correta" no OSD) e `Esc` fecha.

O menu de sessão (Bloquear, Suspender) usa a mesma tela, e o **bloqueio por
falta de uso** também (Sistema → Hardware → Energia → Sem uso; padrão: bloqueia em 10 min e
apaga as telas em 15 min). Esse passa pelo `hypridle`: `loginctl lock-session` →
o `lock_cmd` dele → `qs -c legshell ipc call lock lock`; então qualquer programa que bloqueie
"pelo systemd" também abre esta tela. Antes de suspender, ele espera a tela de
bloqueio aparecer (`inhibit_sleep = 3`). Vídeo tocando no navegador (e outros apps
que pedem "não apagar a tela") seguram o bloqueio e o desligamento das telas. Se a shell recarregar
ou reiniciar com a tela bloqueada, ela volta bloqueada (o arquivo
`$XDG_RUNTIME_DIR/qs-locked` existe enquanto está bloqueada).

> **Se a shell travar com a tela bloqueada**, o Hyprland mostra uma tela de erro
> e mantém tudo bloqueado. Com `misc.allow_session_lock_restore = true` no
> Hyprland, basta ir pra um terminal (`Ctrl+Alt+F3`), entrar e rodar
> `systemctl --user restart legshell`: a shell volta e reassume o bloqueio.

### Senha de administrador (polkit)

Quando um app pede permissão de administrador (montar um disco, `pkexec`,
mudar uma configuração do sistema), a shell mostra um diálogo de senha no meio
da tela, no mesmo estilo da tela de bloqueio. `Enter` autentica, `Esc` recusa.
Testar: `pkexec true`.

Só um agente por sessão: se outro já estiver registrado (o do Noctalia, por
exemplo), o desta shell não consegue e o log avisa *"An authentication agent
already exists"*.

### Tela de login (greetd)

A mesma tela do bloqueio, servindo de tela de login. Tem também o usuário
(editável: clique nele ou `Shift+Tab`), a sessão a iniciar (clique pra trocar;
ela lembra a última) e os botões de reiniciar e desligar. Ela fica com a sua
aparência: cores, wallpaper, cantos, fonte, tamanho do texto e idioma são copiados sozinhos pra
`/var/lib/qs-greeter`, porque o usuário `greeter` não lê a sua home. (Uma fonte
instalada só na sua home, em `~/.local/share/fonts`, não chega lá: a tela de
login usa a padrão.)

Como funciona: o `greetd` roda `greeter/session.sh` como usuário `greeter`. Ele
abre um Hyprland mínimo (`greeter/hyprland.lua`, com cópia do seu
`monitors.lua`), que roda `greeter.qml`. Com a senha certa, ela esmaece e inicia
a sessão escolhida (`/usr/share/wayland-sessions`).

**Testar antes, sem instalar nada** (confere a senha de verdade, não inicia
nada; `Esc` fecha):

```sh
qs -p ~/.config/quickshell/legshell/greeter.qml
```

**Instalar** (precisa de `greetd` já sendo o gerenciador de login):

```sh
sudo ~/.local/share/legshell/greeter/install.sh          # cria /var/lib/qs-greeter
~/.local/share/legshell/greeter/update.sh                # copia a shell pra lá (sem sudo)
sudo ~/.local/share/legshell/greeter/install.sh enable   # o greetd passa a usar
```

O greetd só lê a configuração quando inicia, então vale depois de **reiniciar o
PC**. Sair da sessão não basta: ele reabre a tela de login antiga, que está na
memória. **Não reinicie o `greetd` de dentro da sessão gráfica**: isso a derruba. Depois de mexer no código da
shell, rode o `update.sh` de novo pra tela de login receber as mudanças. A
aparência não precisa disso.

**Se a tela de login não abrir**: `Ctrl+Alt+F2`, entre pelo terminal e rode

```sh
sudo ~/.local/share/legshell/greeter/install.sh disable && sudo systemctl restart greetd
```

O `disable` volta o `/etc/greetd/config.toml` que estava antes. Os logs da tela
de login ficam em `journalctl -t qs-greeter`.

### Prints (`Print`)

Feitos pela própria shell (sem Noctalia, grim ou slurp). Ao apertar `Print`, as
telas **congelam** (menus e tooltips abertos saem no print) e escurecem:

| Ação                   | Captura                                                     |
| ------------------------ | ----------------------------------------------------------- |
| arrastar                 | a área                                                     |
| clicar                   | a janela debaixo do cursor (ou a tela toda, se não houver) |
| `Enter`                | a tela inteira                                              |
| `Esc` / botão direito | cancela                                                     |

Ao soltar, a imagem abre no **swash** (pra anotar e salvar/copiar de lá). Com
`Shift` segurado, ela só vai pra área de transferência. No Hyprland:
`hl.bind("Print", hl.dsp.exec_cmd("qs -c legshell ipc call screenshot region"))`.

### Wallpaper

Desenhado pela própria shell (sem `hyprpaper`/`swww`): uma janela por monitor,
na camada de fundo, cobrindo a tela toda (inclusive atrás da barra). A imagem é
cortada pra preencher a tela e decodificada no tamanho do monitor. Trocar faz um
*fade* de ~0,7 s.

A imagem é a **mesma** que o tema dinâmico usa (fica no `theme.json`), então
wallpaper e cores nunca ficam desencontrados:

- `qs -c legshell ipc call wallpaper set <caminho>`: troca **só** a imagem. Se a fonte das
  cores for o wallpaper, as cores acompanham; se for uma paleta, a paleta fica.
- `qs -c legshell ipc call theme setSource wallpaper`: passa as cores pra imagem atual.

Sem imagem nenhuma, o fundo fica na cor `surface` do tema. Se a shell reiniciar
(ou cair), o fundo some por ~1 s até ela voltar.

### Tema e cores

As cores vêm de **uma de duas fontes**, e dá pra trocar a qualquer hora:

- **Paleta** (escolha manual): um arquivo em `theme/palettes/`. Vêm 27 (as do
  Noctalia; a padrão é `Limine Splash`). Pra criar a sua, copie um desses JSON,
  renomeie e edite as cores; ele aparece sozinho na lista.
- **Wallpaper** (dinâmico): o `matugen` gera as cores a partir de uma imagem
  (Material You). Enquanto gera (ou se o `matugen` falhar), a paleta
  continua valendo.

Por cima de qualquer uma das duas, dá pra **forçar uma cor específica** à mão
(`qs -c legshell ipc call theme setColor primary "#ff5555"`).

Tudo muda **ao vivo** e fica salvo em
`~/.local/state/quickshell/by-shell/<hash>/theme.json`, que também pode ser
editado à mão (a shell percebe quando o arquivo é salvo). Os comandos estão na seção 7.

Nomes de cores: `primary`, `secondary`, `tertiary`, `error`, `surface`,
`surfaceVariant`, `outline`, `shadow`, `hover` e as versões `...Text` (a cor do
texto/ícone **em cima** daquela cor, ex.: `primaryText`).

### Cores dos outros apps

Sempre que o tema muda (paleta, wallpaper, escuro/claro, cor forçada), a shell
regrava os arquivos de cor dos outros apps:

| App                                                              | Arquivo                                                          | Pra ele usar                                                       |
| ---------------------------------------------------------------- | ---------------------------------------------------------------- | ------------------------------------------------------------------ |
| GTK 3 / 4 (com o tema `adw-gtk3`, do pacote `adw-gtk-theme`) | `~/.config/gtk-3.0/quickshell.css`, `gtk-4.0/quickshell.css` | `@import url("quickshell.css");` no `gtk.css` de cada pasta    |
| kitty                                                            | `~/.config/kitty/themes/quickshell.conf`                       | `include themes/quickshell.conf` no `kitty.conf`               |
| alacritty                                                        | `~/.config/alacritty/themes/quickshell.toml`                   | `import = ["~/.config/alacritty/themes/quickshell.toml"]`        |
| btop                                                             | `~/.config/btop/themes/quickshell.theme`                       | `color_theme = "quickshell"` no `btop.conf`                    |
| Qt (qt6ct)                                                       | `~/.config/qt6ct/colors/quickshell.conf`                       | `color_scheme_path=` e `custom_palette=true` no `qt6ct.conf` |
| Apps KDE                                                         | `~/.local/share/color-schemes/quickshell.colors`               | a shell já põe as cores no `kdeglobals`                        |

O kitty e o alacritty trocam na hora; os outros, ao reabrir o app. O escuro/claro
também vai pro `gsettings` (`color-scheme` e `gtk-theme`), que navegadores e apps
GTK seguem. As 16 cores do terminal vêm da paleta (as paletas trazem as delas);
com o wallpaper, são vermelho, verde, amarelo, azul etc. puxados um pouco pro tom
do tema. Os modelos ficam em `theme/AppTemplates.js`.

---

## 7. Comandos de IPC (pra atalhos)

Com a LegShell, sempre com `-c legshell` (a config dela não é a "default" do
Quickshell): `qs -c legshell ipc call <alvo> <função>`. Para ver tudo o que existe:
`qs -c legshell ipc show`.

Formato: `qs -c legshell ipc call <alvo> <função> [valores]`. A lista completa, direto da
shell que está rodando: `qs ipc show`.

**Padrão** (vale pra todos os alvos):

- painéis: `toggle` / `open` / `close`;
- alvo com **um** valor principal: `set` / `get` (e `up` / `down`, `toggle<Nome>`);
- alvo com **vários** ajustes: `set<Nome>` / `toggle<Nome>` / `reset<Nome>` / `list<Nome>` / `get`;
- funções que recebem um valor respondem `ok` ou dizem o que está errado.

| Alvo              | Função                                                          | Faz                                                                                                                                                                                                                                               |
| ----------------- | ----------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `launcher`      | `toggle` / `open` / `close`                                 | abre/fecha o launcher (seção Todos)                                                                                                                                                                                                             |
|                   | `toggleSection <seção>`                                       | abre numa seção; se já está aberto **nela**, fecha (é o que as teclas das abas chamam)                                                                                                                                                 |
|                   | `openSection <seção>`                                         | só abre numa seção. Seções: `all`, `apps`, `clipboard`, `emoji`, `notifications`, `hardware`, `settings`, `media` (`clipboard`/`emoji` abrem a aba Colar, `hardware`/`settings` a aba Sistema, cada um na sua parte) |
| `clipboard`     | `remove <id>`                                                   | apaga um item do histórico (o id vem do `list`)                                                                                                                                                                                                |
|                   | `clear`                                                         | apaga **todo** o histórico (`cliphist wipe`, sem volta)                                                                                                                                                                                  |
|                   | `list`                                                          | `id` e prévia de cada item, do mais novo pro mais velho                                                                                                                                                                                        |
| `notifications` | `toggleDnd`                                                     | liga/desliga o Não perturbe                                                                                                                                                                                                                      |
|                   | `clear`                                                         | limpa o histórico                                                                                                                                                                                                                                |
| `session`       | `toggle` / `open` / `close`                                 | menu de sessão                                                                                                                                                                                                                                   |
| `lock`          | `lock`                                                          | bloqueia a tela (`Super+L`). Não existe "unlock": só a senha desbloqueia                                                                                                                                                                      |
|                   | `preview` / `closePreview`                                    | a tela de bloqueio numa janela comum, sem bloquear (a senha é conferida)                                                                                                                                                                         |
|                   | `get`                                                           | `locked` / `preview` / `unlocked`                                                                                                                                                                                                           |
| `windows`       | `next` / `previous`                                           | abre o seletor de janelas / anda nele (`Super+Tab` / `Super+Shift+Tab`)                                                                                                                                                                       |
|                   | `confirm` / `close`                                           | vai pra janela selecionada / fecha sem trocar                                                                                                                                                                                                     |
| `screenshot`    | `region`                                                        | print: escolher área / janela / tela (a tecla `Print`)                                                                                                                                                                                         |
|                   | `screen`                                                        | print da tela com foco, direto (abre no swash)                                                                                                                                                                                                    |
|                   | `cancel`                                                        | fecha a seleção do print                                                                                                                                                                                                                        |
| `wallpaper`     | `set <caminho>`                                                 | troca a imagem (absoluto ou `~/...`); a fonte das cores não muda                                                                                                                                                                               |
|                   | `get`                                                           | caminho atual                                                                                                                                                                                                                                     |
| `theme`         | `setSource palette` / `wallpaper`                             | de onde vêm as cores                                                                                                                                                                                                                             |
|                   | `setPalette "<nome>"`                                           | usa uma paleta de `theme/palettes/` (e a fonte vira paleta)                                                                                                                                                                                     |
|                   | `listPalettes`                                                  | lista as paletas                                                                                                                                                                                                                                  |
|                   | `setMode dark` / `light`, `toggleMode`                      | escuro / claro / alterna                                                                                                                                                                                                                          |
|                   | `setScheme <estilo>`                                            | estilo do matugen: `tonal-spot` (padrão), `content`, `vibrant`, `expressive`, `fidelity`, `fruit-salad`, `monochrome`, `neutral`, `rainbow`                                                                                    |
|                   | `setColor <cor> "#rrggbb"`                                      | força uma cor à mão, por cima da fonte                                                                                                                                                                                                         |
|                   | `resetColor <cor>` / `resetColors`                            | tira uma / todas as cores forçadas                                                                                                                                                                                                               |
|                   | `regenerate`                                                    | roda o matugen de novo (ex.: a imagem mudou mas manteve o nome)                                                                                                                                                                                   |
|                   | `get`                                                           | configuração, erros e as cores em uso (JSON)                                                                                                                                                                                                    |
| `preferences`   | `setLanguage pt` / `en`                                       | idioma                                                                                                                                                                                                                                            |
|                   | `setRadius <0-24>`                                              | cantos arredondados, em px                                                                                                                                                                                                                        |
|                   | `setTransparency <0-70>`                                        | transparência da barra e dos painéis, em %                                                                                                                                                                                                      |
|                   | `setFont "<nome>"` / `resetFont`                              | fonte da barra e dos painéis / volta ao padrão (`Noto Sans Mono`)                                                                                                                                                                             |
|                   | `listFonts`                                                     | fontes oferecidas (o `*` é a em uso)                                                                                                                                                                                                           |
|                   | `setFontSize <10-16>`                                           | tamanho do texto, em px (o pequeno e o grande acompanham, ±2)                                                                                                                                                                                    |
|                   | `setWallpaperDir <pasta>`                                       | pasta que a página Wallpaper lista                                                                                                                                                                                                               |
|                   | `setPosition <painel> <lugar>`                                  | `bar` top/bottom · `notifications` top-left, top-center, top-right, bottom-left, bottom-center, bottom-right, custom · `osd` top/center/bottom/custom · `launcher` center/top/custom (`custom` = o lugar salvo)                      |
|                   | `setCustomPosition <painel> <x> <y>`                            | `notifications`/`osd`/`launcher` com o canto superior esquerdo em x, y (px no monitor)                                                                                                                                                      |
|                   | `setLauncherSize <largura> <altura>`                            | tamanho fixo do launcher em px (`0 0` = o padrão, que acompanha o tamanho do texto)                                                                                                                                                            |
|                   | `setLauncherList <25-75>`                                       | quanto da largura do launcher fica com a lista, em % (a prévia fica com o resto; padrão 40)                                                                                                                                                     |
|                   | `get`                                                           | preferências atuais                                                                                                                                                                                                                              |
| `volume`        | `set <0-100>`                                                   | volume da saída em uso                                                                                                                                                                                                                           |
|                   | `up` / `down`                                                 | ±5% (pras teclas de volume)                                                                                                                                                                                                                      |
|                   | `toggleMute`                                                    | muda/desmuta                                                                                                                                                                                                                                      |
|                   | `get`                                                           | volume e dispositivo                                                                                                                                                                                                                              |
| `mic`           | `set` / `up` / `down` / `toggleMute` / `get`            | o mesmo, pro microfone em uso                                                                                                                                                                                                                     |
| `audio`         | `listOutputs` / `listInputs`                                  | dispositivos (o `*` é o em uso), com o id                                                                                                                                                                                                      |
|                   | `setOutput "<nome ou id>"` / `setInput ...`                   | troca o dispositivo em uso (parte do nome basta: `echo`)                                                                                                                                                                                        |
|                   | `get`                                                           | saída e entrada em uso, com volume                                                                                                                                                                                                               |
| `media`         | `toggle` / `play` / `pause`                                 | tocar/pausar o player atual (o que está tocando, senão o último que tocou)                                                                                                                                                                     |
|                   | `next` / `previous`                                           | próxima / anterior                                                                                                                                                                                                                               |
|                   | `listPlayers` / `get`                                         | players abertos (o `*` é o atual) / o que está tocando                                                                                                                                                                                        |
| `keyboard`      | `refresh`                                                       | lê os LEDs de Caps/Num Lock agora (ligado às teclas no `binds.lua`)                                                                                                                                                                           |
| `placement`     | `edit notifications` / `edit osd` / `edit launcher`         | abre o editor de posição (e tamanho, no launcher) desse painel                                                                                                                                                                                  |
|                   | `cancel`                                                        | fecha o editor sem salvar                                                                                                                                                                                                                         |
| `powerprofile`  | `set power-saver` / `balanced` / `performance`              | perfil de energia                                                                                                                                                                                                                                 |
|                   | `up` / `down`                                                 | perfil seguinte / anterior (para nas pontas)                                                                                                                                                                                                      |
|                   | `get`                                                           | perfil atual (e se o desempenho está sendo reduzido)                                                                                                                                                                                             |
| `idle`          | `setLock <min>` / `setScreenOff <min>` / `setSuspend <min>` | tempo sem uso até bloquear / apagar as telas / suspender (`0` = nunca)                                                                                                                                                                         |
|                   | `toggleKeepAwake`                                               | liga/desliga o "Manter acordado"                                                                                                                                                                                                                  |
|                   | `get`                                                           | os tempos e se está mantendo acordado                                                                                                                                                                                                            |
| `brightness`    | `set <0-100>`                                                   | brilho de todos os monitores                                                                                                                                                                                                                      |
|                   | `up` / `down`                                                 | ±10% em todos, com OSD (pras teclas de brilho)                                                                                                                                                                                                   |
|                   | `get`                                                           | brilho de cada monitor                                                                                                                                                                                                                            |
| `nightlight`    | `setMode on` / `off` / `auto`                               | ligada / desligada / automática (por horário)                                                                                                                                                                                                   |
|                   | `toggle`                                                        | acende se apagada, apaga se acesa (pra um atalho)                                                                                                                                                                                                 |
|                   | `setTemperature <2500-6000>`                                    | temperatura, em K                                                                                                                                                                                                                                 |
|                   | `get`                                                           | modo, se está ativa, temperatura e horário                                                                                                                                                                                                      |
| `appthemes`     | `apply`                                                         | regrava agora os arquivos de cor dos outros apps                                                                                                                                                                                                  |

---

## 8. O que depende do hardware / desta máquina

Funciona sem mudar nada, mas vale saber o que pode não aparecer:

| Recurso                                        | Depende de                                                                     | Se não tiver                                                                                                                                                               |
| ---------------------------------------------- | ------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Uso da GPU (barra)                             | GPU **Intel** (driver `i915` ou `xe`)                                | o indicador se esconde sozinho                                                                                                                                              |
| Temperatura da CPU (`services/SysInfo.qml`)  | sensor `coretemp` (Intel), `k10temp`/`zenpower` (AMD)                    | fica em 0                                                                                                                                                                   |
| OSD de Caps/Num Lock                           | LEDs do teclado em `/sys/class/leds/*::capslock`                             | não aparece                                                                                                                                                                |
| Indicador da câmera (barra)                   | webcam USB comum (driver `uvcvideo`)                                         | o ícone da câmera não aparece (microfone e tela continuam)                                                                                                               |
| Brilho (Hardware, IPC `brightness`)          | monitor **externo** com DDC/CI ligado (no menu do monitor) + `ddcutil` | os itens de brilho não aparecem; tela de notebook (`/sys/class/backlight`) **ainda não** é suportada                                                             |
| Luz noturna (Hardware, IPC `nightlight`)     | `hyprsunset` (Hyprland), pacote obrigatório                                  | — |
| Bluetooth (Hardware)                           | adaptador + `bluetooth.service` ativo                                        | aparece "Nenhum adaptador encontrado"                                                                                                                                       |
| Wi-Fi (Hardware)                               | placa Wi-Fi gerenciada pelo NetworkManager                                     | os itens de Wi-Fi não aparecem                                                                                                                                             |
| Apps de terminal, `nmtui`, comandos `>`       | um terminal: o escolhido em Configurações → Aplicativos, senão o `$TERMINAL`, senão o primeiro instalado (kitty, alacritty, foot, ghostty, wezterm, konsole, gnome-terminal, xterm, xdg-terminal-exec) | sem nenhum, tenta `kitty` |
| Abrir apps pelo systemd                        | `uwsm` (cada app no seu escopo, como nos atalhos)                                | os apps abrem direto (Configurações → Aplicativos mostra qual vale) |

Os monitores **não** estão fixos no código: a barra aparece em todas as telas
e os painéis abrem no monitor com foco.

---

## 9. Dados que não vão junto (opcional)

| O quê                                                           | Onde                                                           | Copiar?                                                                      |
| ---------------------------------------------------------------- | -------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| Contagem de uso dos apps (ordem no launcher)                     | `~/.local/state/quickshell/by-shell/<hash>/launcher.json`    | opcional; o `<hash>` muda conforme o caminho da config                     |
| Idioma, cantos e pasta de wallpapers                             | `~/.local/state/quickshell/by-shell/<hash>/preferences.json` | opcional; sem ele, português e cantos de 12 px                              |
| Escolhas do tema e o wallpaper (paleta, imagem, cores forçadas) | `~/.local/state/quickshell/by-shell/<hash>/theme.json`       | opcional; sem ele, começa na paleta `Limine Splash`                       |
| Histórico do clipboard                                          | `~/.cache/cliphist/db`                                       | **cuidado**: guarda tudo o que foi copiado, **sem criptografia** |

### Atualizar os ícones Lucide

Instruções no topo de `tools/gen-lucide-icons.py` (baixa o pacote `lucide-static`
com `npm pack`, copia a fonte e regenera `theme/Icons.qml`).

---

## 10. Problemas comuns

- **Atalhos do Hyprland pararam de funcionar** → a shell provavelmente travou com o
  launcher aberto (submap ativo). Aperte **`Super+Esc`**. A shell também sai do
  submap sozinha toda vez que inicia (e o systemd a reinicia se ela crashar).
- **A barra não apareceu no login** → `systemctl --user status quickshell` e
  `journalctl --user -u legshell -b`. Se o serviço nem tentou subir, a sessão
  provavelmente não ativou o `graphical-session.target` (veja a seção 3.1).
- **`qs ipc` responde "Not ready to accept queries yet"** → salve qualquer `.qml`
  com uma mudança real pra forçar um reload. (`touch` não basta: o Quickshell
  ignora arquivos com o conteúdo igual.)
- **Ícone aparece como "?"** → nome errado; os nomes estão em
  [https://lucide.dev/icons](https://lucide.dev/icons) e o `qs log` avisa qual foi.
- **Notificações não chegam** → outro programa é o servidor:
  `busctl --user status org.freedesktop.Notifications | grep Comm`.
