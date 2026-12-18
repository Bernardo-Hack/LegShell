# LegShell

**LegShell**: bar, launcher, notifications, OSD, screenshots, lock screen, **login screen**,
password agent (polkit) and the other apps' colors, made with
[Quickshell](https://quickshell.org) for **Hyprland** — together with a Hyprland config (in Lua) ready for them. It can fully replace Noctalia ([how](docs/install.md#410-coming-from-noctalia)).

Tested with: **CachyOS/Arch**, **Hyprland 0.57.2 (Lua config)**, **Quickshell 0.3.2**.

## Screenshots

|                                                                                       |                                                                          |
| ------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| ![Launcher: Apps](docs/screenshots/launcher-apps.webp)                                | ![Launcher: Emojis](docs/screenshots/launcher-emoji.webp)                |
| **Launcher**: tabs on top, list on the left, preview on the right (`Super+D`) | **Emojis** (`Super+.`)                                           |
| ![Launcher: Hardware](docs/screenshots/launcher-hardware.webp)                        | ![Launcher: Settings](docs/screenshots/launcher-settings.webp)           |
| **Hardware**: audio, brightness, network, Bluetooth, power (`Super+X`)        | **Settings**: appearance, theme, wallpaper, language (`Super+Z`) |
| ![Launcher: Media](docs/screenshots/launcher-media.webp)                              | ![Window switcher](docs/screenshots/switcher.webp)                       |
| **Media**, with the visualizer (`Super+A`)                                    | **Window switcher** around the cursor (`Super+Tab`)              |
| ![Session menu](docs/screenshots/session.webp)                                        | ![Volume OSD](docs/screenshots/osd.webp)                                 |
| **Session menu** (`Super+Alt+C`)                                              | Volume **OSD**, with the device                                    |
| ![Lock screen](docs/screenshots/lock.webp)                                            | ![Login screen](docs/screenshots/greeter.webp)                           |
| **Lock screen** (`Super+L`)                                                   | **Login screen** (greetd): session and power buttons               |

(The screenshots are in `docs/screenshots/`.)

## Quick install

```sh
curl -fsSL https://raw.githubusercontent.com/Bernardo-Hack/quickshell/main/install.sh | bash
```

It clones LegShell into `~/.local/share/legshell` itself and installs from
there. Options go after
`bash -s --` (`... | bash -s -- --integrate`). From a clone you made
yourself, the same is `~/.local/share/legshell/install.sh`.

`install.sh` does what [docs/install.md](docs/install.md) describes: installs the missing packages
(`packages.txt`; those not in your repositories go through `paru` or `yay`, if
present), creates the links, generates your `user/` files, installs and
enables the services and checks the config with Hyprland itself before
applying it. It only asks for `sudo` for packages and system services. It can
run again: whatever is already done is skipped, and your `user/` files are
never overwritten.

- **Full** (default): LegShell's Hyprland config. Your `~/.config/hypr` is
  copied to `~/.config/hypr.bak-<date>`; its other files (`hypridle.conf`,
  `xdph.conf`, scripts…) stay in place. The monitors (as they are right now)
  go to `user/monitors.lua` and the keyboard layout (`localectl`) to
  `user/inputs.lua`.
- **`--integrate`**: keeps your config (it must be `hyprland.lua`) and appends a
  `require("legshell.integrate")` at its end, which brings only the shell's
  binds, the launcher submap and the blur. At the end, it lists the keys that
  ended up with two binds (yours and LegShell's).

Options: `--dry-run` (shows what it would do, without changing anything),
`--yes` (accepts the default answers), `--no-packages`, `--greeter` (the login
screen too, [details](docs/install.md#47-login-screen-optional)), `--no-start`. What it did is recorded in
`~/.local/state/legshell/install.env`.

```sh
~/.local/share/legshell/update.sh      # git pull (fast-forward only) + install.sh again + restarts the shell
~/.local/share/legshell/uninstall.sh   # undoes it: services, links, your ~/.config/hypr back
```

`uninstall.sh` keeps the packages, the repo folder and the shell's settings
(`--purge` deletes those too). LegShell's config, with your `user/` files, is
kept in `~/.config/hypr.legshell-<date>`.

Coming from Noctalia: [docs/install.md, 4.10](docs/install.md#410-coming-from-noctalia).
Something not working: [common problems](docs/install.md#8-common-problems).

## Documentation

|                                                                |                                                                                                                                         |
| -------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| [docs/install.md](docs/install.md)                              | packages, what the installer changes, manual install, NVIDIA, coming from Noctalia, what depends on the hardware, common problems       |
| [docs/usage.md](docs/usage.md)                                  | the bar, the launcher and its sections, notifications, lock and login screens, screenshots, wallpaper, theme and the other apps' colors |
| [docs/ipc.md](docs/ipc.md)                                      | the `qs -c legshell ipc call ...` commands, for your own binds and scripts                                                            |
| [docs/development.md](docs/development.md)                      | repository layout, conventions, `tools/check.sh`                                                                                      |
| [docs/bar.md](docs/bar.md), [docs/launcher.md](docs/launcher.md) | how the bar and the launcher work inside                                                                                                |
| [CHANGELOG.md](CHANGELOG.md)                                    | what changed in each version                                                                                                            |

## AI use

LegShell was built with the help of AI: some of the code was written with
[Claude Code](https://claude.com/claude-code), in sessions where I described what I wanted, reviewed the changes,
made corrections and tested them on my own setup. Claude also wrote most of the
commit messages so most commits carry a `Co-Authored-By: Claude` line.
Every feature is used daily on my machine, and `tools/check.sh` runs before each commit.

## License

MIT ([LICENSE](LICENSE)). Some bundled parts come from other projects (Unicode's
emoji data, the Lucide icon font, parts of CachyOS's Hyprland config) and keep
their own licenses: see [THIRD-PARTY.md](THIRD-PARTY.md).
