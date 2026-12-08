# Third-party material

LegShell's own code is under the MIT license ([LICENSE](LICENSE)). These parts
come from other projects and keep their own licenses.

| What | Where in this repo | From | License |
|---|---|---|---|
| Emoji data | `shell/assets/emoji.json` | [Noctalia](https://github.com/noctalia-dev/noctalia-shell) | MIT — [shell/assets/LICENSE-emoji](shell/assets/LICENSE-emoji) |
| Color palettes (and their JSON format) | `shell/theme/palettes/*.json` | [Noctalia](https://github.com/noctalia-dev/noctalia-shell) | MIT — same notice as above |
| Lucide icon font and icon names | `shell/assets/fonts/lucide.ttf`, `shell/theme/Icons.qml` (generated) | [Lucide](https://lucide.dev) (`lucide-static`) | ISC — [shell/assets/fonts/LICENSE-lucide](shell/assets/fonts/LICENSE-lucide) |
| Window rules | `hypr/user/rules.lua` (most of it) | CachyOS's Hyprland config, [cachyos-hypr-noctalia](https://github.com/CachyOS/cachyos-hypr-noctalia) (`etc/skel/.config/hypr/config/windowrules.lua`) | GPL-1.0-only, as declared by its package (the source repository has no license file) |
| Some binds and settings | `hypr/user/binds.lua`, `hypr/user/misc.lua` (parts) | same CachyOS config (`binds.lua`, `misc.lua`) | same as above |
| Animation curves | `hypr/user/animations.lua` (the `hl.curve` definitions) | the beziers: Hyprland's [example config](https://github.com/hyprwm/Hyprland/blob/main/example/hyprland.lua); `overshoot` and the springs: the same CachyOS config | Hyprland: BSD-3-Clause; CachyOS config: as above |

The files that contain CachyOS material say so in their first lines (install.sh
copies these models into `~/.config/hypr/user/`, header included). If you
redistribute them, keep that note and this file.

Not bundled, only used at runtime: Quickshell, Hyprland, matugen, cava, cliphist,
fd and the other packages listed in `packages.txt`, each under its own license.
The login screen copies the `Bibata-Modern-Ice` cursor from your own home if it
is installed there; it is not part of this repository.
