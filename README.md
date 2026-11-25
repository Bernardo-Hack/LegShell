# Quickshell: instalação num computador novo

Barra, menu de sessão, notificações, OSD e launcher (apps, clipboard e notificações)
feitos em [Quickshell](https://quickshell.org) para **Hyprland**.

Testado com: **CachyOS/Arch**, **Hyprland 0.57.2 (config em Lua)**, **Quickshell 0.3.2**.

---

## 1. Pacotes

```sh
sudo pacman -S quickshell hyprland uwsm \
    pipewire wireplumber networkmanager \
    wl-clipboard cliphist \
    kitty pavucontrol \
    noto-fonts ttf-fantasque-nerd
```

| Pacote | Pra quê |
|---|---|
| `quickshell` | a shell em si (comando `qs`) |
| `hyprland` (≥ 0.57, config **em Lua**) | workspaces, janela ativa, submap do launcher, colar automático (`hyprctl eval`) |
| `uwsm` | o launcher abre os apps com `uwsm app --` (igual aos atalhos do Hyprland) |
| `pipewire` + `wireplumber` | volume, mute do microfone, OSD de volume |
| `networkmanager` | indicador de rede (e o `nmtui` do clique) |
| `wl-clipboard` + `cliphist` | histórico do clipboard (gravado pelo `cliphist.service`, seção 3.1) |
| `kitty` | apps de terminal do launcher, `nmtui` da rede |
| `pavucontrol` | clique direito no volume |
| `noto-fonts` | fonte do texto (`Noto Sans Mono`) |
| `ttf-fantasque-nerd` | fonte mono (`FantasqueSansM Nerd Font`) |

**Não precisa instalar:** a fonte de ícones **Lucide** já vem dentro da pasta
(`assets/fonts/lucide.ttf`).

Opcionais: `libnotify` (`notify-send`, pra testar notificações), `python` + `npm`
(só pra atualizar o Lucide; veja a seção 8).

---

## 2. Copiar a pasta

A pasta está no repositório **privado** `Bernardo-Hack/quickshell` no GitHub:

```sh
gh auth login            # se ainda não estiver logado (repositório privado)
gh repo clone Bernardo-Hack/quickshell ~/.config/quickshell
```

(Sem git: copie a pasta inteira pra `~/.config/quickshell/` com `rsync`, pendrive...)

- **Não copie** o `.qmlls.ini`: é um link que o próprio Quickshell gera
  (aponta pra `/run/user/...` e seria um link quebrado na outra máquina).
  O `.gitignore` já deixa ele de fora.

---

## 3. Hyprland

Os caminhos abaixo são os da config atual (`~/.config/hypr/config/*.lua`).

### 3.1 Iniciar a shell: serviço do systemd (recomendado)

A shell roda como **serviço de usuário do systemd**, não pelo autostart do Hyprland.
Uma cópia do serviço está em `systemd/quickshell.service` nesta pasta:

```sh
mkdir -p ~/.config/systemd/user
cp ~/.config/quickshell/systemd/quickshell.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now quickshell.service
```

Por que systemd:
- **`Restart=on-failure`**: se a shell travar/crashar, volta sozinha em 1s
  (e, ao voltar, tira o Hyprland do submap do launcher se ele tiver ficado preso).
- **`PartOf=graphical-session.target`**: sobe com a sessão gráfica e para no logout.
- Logs no journal: `journalctl --user -u quickshell -f`.
- `systemctl --user restart quickshell` pra reiniciar.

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

> **Detalhe do systemd**: tudo que a shell inicia fica no grupo de processos
> dela, e morre junto se o serviço reiniciar. Por isso os apps são abertos com
> `uwsm app -- ...` (cada um vira sua própria unidade), e o `wl-copy` do
> clipboard roda com `systemd-run --user --scope` (mais leve, ~3ms). Se criar um
> botão que abre um programa, use `uwsm app --` também.

### 3.2 Atalhos e o submap do launcher (obrigatório)

Em `binds.lua`. O **submap** é necessário: enquanto o launcher está aberto, a
shell coloca o Hyprland nele, pra que `Super+1/2/3/4` cheguem no launcher
(filtros de seção) em vez de acionar os atalhos normais.

```lua
-- Atalho do launcher (usado aqui E no submap, pra mesma tecla abrir e fechar)
local launcherBind = mainMod .. " + Space"
hl.bind(launcherBind, hl.dsp.exec_cmd("qs ipc call launcher toggle"))

-- Menu de sessão
hl.bind(mainMod .. " + ALT + C", hl.dsp.exec_cmd("qs ipc call session toggle"))

-- Submap do launcher (deixe no FIM do arquivo, depois de definir launcherBind)
hl.define_submap("qs-launcher", function()
    hl.bind(mainMod .. " + Escape", hl.dsp.submap("reset")) -- saída de emergência
    hl.bind(launcherBind, hl.dsp.exec_cmd("qs ipc call launcher toggle"))
end)
```

> **O nome `qs-launcher` precisa ser exatamente esse**: é o que
> `services/Launcher.qml` ativa/desativa via `hyprctl eval`.

Atalhos extras que dá pra criar (todos via `qs ipc call ...`, veja a seção 6):
`Super+V` → `launcher clipboard`, teclas de volume/mídia etc.

---

## 4. Se o Noctalia também estiver instalado

As duas shells convivem, com dois cuidados:

1. **Notificações**: só um programa pode ser o servidor de notificações.
   Desligue o do Noctalia:
   ```sh
   noctalia msg config-set notification.enable_daemon false
   ```
   (pra voltar: `... true`). O Quickshell assume sozinho quando o outro sai.

2. **Bloquear tela**: as ações **Bloquear** e **Suspender** do menu de sessão
   ainda usam `noctalia msg session lock` (provisório, até existir uma tela de
   bloqueio própria). **Sem o Noctalia, essas duas ações não bloqueiam a tela**:
   troque o comando em `services/Session.qml` (ex.: `hyprlock`, `loginctl lock-session`).

Os dois também guardam histórico do clipboard ao mesmo tempo (inofensivo, só duplicado).

---

## 5. Primeiro início e conferência

```sh
systemctl --user status quickshell   # deve estar "active (running)"
qs log                  # erros e avisos (WARN/ERROR)
journalctl --user -u quickshell -b   # histórico do serviço (crashes, reinícios)
qs ipc show             # deve listar: launcher, notifications, session
notify-send "Teste" "Olá"   # deve aparecer um popup no canto inferior esquerdo
systemctl --user status cliphist   # deve estar "active (running)"
cliphist list           # depois de copiar algo, deve listar o histórico
```

Checklist rápido:
- [ ] Barra aparece em todos os monitores
- [ ] `Super+Space` abre e fecha o launcher; `Super+1` (All) a `Super+4` trocam de seção
- [ ] Popup de notificação aparece; o sino da barra mostra a contagem
- [ ] Mudar o volume mostra o OSD
- [ ] Copiar um texto e ver no launcher (seção Clipboard)

---

## 6. Comandos de IPC (pra atalhos)

| Comando | Faz |
|---|---|
| `qs ipc call launcher toggle` | abre/fecha o launcher (seção Tudo) |
| `qs ipc call launcher clipboard` | abre direto no Clipboard |
| `qs ipc call launcher section <key>` | abre numa seção: `apps`, `clipboard`, `notifications` |
| `qs ipc call notifications toggle` | abre/fecha a seção Notificações |
| `qs ipc call notifications dnd` | liga/desliga o Não perturbe |
| `qs ipc call notifications clear` | limpa o histórico de notificações |
| `qs ipc call session toggle` | menu de sessão |

---

## 7. O que depende do hardware / desta máquina

Funciona sem mudar nada, mas vale saber o que pode não aparecer:

| Recurso | Depende de | Se não tiver |
|---|---|---|
| Uso da GPU (barra) | GPU **Intel** (driver `i915` ou `xe`) | o indicador se esconde sozinho |
| Temperatura da CPU (`services/SysInfo.qml`) | sensor `coretemp` (Intel), `k10temp`/`zenpower` (AMD) | fica em 0 |
| OSD de Caps/Num Lock | LEDs do teclado em `/sys/class/leds/*::capslock` | não aparece |
| Apps de terminal, `nmtui`, colar em terminal | `kitty` (fixo no código) | troque `kitty` em `launcher/providers/AppsProvider.qml` e `bar/widgets/NetworkIndicator.qml` |
| Abrir apps, pavucontrol, nmtui | `uwsm` | troque o `uwsm app --` (em `AppsProvider.qml`, `Volume.qml`, `NetworkIndicator.qml`); sem uwsm, use também o autostart do Hyprland em vez do systemd (seção 3.1) |

Os monitores **não** estão fixos no código: a barra aparece em todas as telas
e os painéis abrem no monitor com foco.

---

## 8. Dados que não vão junto (opcional)

| O quê | Onde | Copiar? |
|---|---|---|
| Contagem de uso dos apps (ordem no launcher) | `~/.local/state/quickshell/by-shell/<hash>/launcher.json` | opcional; o `<hash>` muda conforme o caminho da config |
| Histórico do clipboard | `~/.cache/cliphist/db` | **cuidado**: guarda tudo o que foi copiado, **sem criptografia** |

### Atualizar os ícones Lucide

Instruções no topo de `tools/gen-lucide-icons.py` (baixa o pacote `lucide-static`
com `npm pack`, copia a fonte e regenera `theme/Icons.qml`).

---

## 9. Problemas comuns

- **Atalhos do Hyprland pararam de funcionar** → a shell provavelmente travou com o
  launcher aberto (submap ativo). Aperte **`Super+Esc`**. A shell também sai do
  submap sozinha toda vez que inicia (e o systemd a reinicia se ela crashar).
- **A barra não apareceu no login** → `systemctl --user status quickshell` e
  `journalctl --user -u quickshell -b`. Se o serviço nem tentou subir, a sessão
  provavelmente não ativou o `graphical-session.target` (veja a seção 3.1).
- **`qs ipc` responde "Not ready to accept queries yet"** → salve qualquer `.qml`
  com uma mudança real pra forçar um reload. (`touch` não basta: o Quickshell
  ignora arquivos com o conteúdo igual.)
- **Ícone aparece como "?"** → nome errado; os nomes estão em
  <https://lucide.dev/icons> e o `qs log` avisa qual foi.
- **Notificações não chegam** → outro programa é o servidor:
  `busctl --user status org.freedesktop.Notifications | grep Comm`.
