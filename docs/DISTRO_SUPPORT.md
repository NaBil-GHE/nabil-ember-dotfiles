# Distribution Support — Ubuntu & Arch Linux

`Nabil Ember` separates **distribution-specific package installation** (`scripts/install-deps-*.sh`) from **shared KDE Plasma 6 configuration deployment** (`install.sh`).

## Supported Distributions

| Aspect | Ubuntu / Debian (24.04 / 26.04) | Arch Linux / EndeavourOS / CachyOS |
| --- | --- | --- |
| **Package Installer** | `scripts/install-deps-ubuntu.sh` (`apt-get`) | `scripts/install-deps-arch.sh` (`pacman`) |
| **Fonts** | `fonts-hack`, `fonts-ubuntu` | `ttf-hack`, `ttf-ubuntu-font-family` |
| **PipeWire CLI** | `wireplumber` (`wpctl`) | `wireplumber` (`wpctl`) |
| **ZRAM Package** | `systemd-zram-generator` | `zram-generator` |
| **Lock Screen Greeter** | `/usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet` | `/usr/lib/kscreenlocker_greet` |
| **Icon Fallback** | `Yaru-red-dark` → `breeze-dark` | `breeze-dark` (`breeze-icons`) |

## Installation

### Ubuntu
```bash
git clone https://github.com/NaBil-GHE/nabil-ember-dotfiles.git ~/nabil-ember-dotfiles
cd ~/nabil-ember-dotfiles
./install.sh --dry-run
./install.sh --with-deps --theme=ember
```

### Arch Linux
```bash
git clone https://github.com/NaBil-GHE/nabil-ember-dotfiles.git ~/nabil-ember-dotfiles
cd ~/nabil-ember-dotfiles
./install.sh --dry-run
./install.sh --with-deps --theme=ember
```

### Optional Flags (Both Distros)
- `--with-vscode` — Merges Nabil Ember colors & file-watcher exclusions into `~/.config/Code/User/settings.json`.
- `--with-zram` — Installs and enables `zstd` ZRAM (`50%` RAM, priority `100`) + `vm.swappiness=10`.
- `--theme=ember|nordic|minimal|ice` — Sets initial theme.
- `-y, --yes` — Non-interactive mode.

## Rollback
```bash
./uninstall.sh
```
Logs are recorded in `~/.local/state/nabil-ember/install.log` and `uninstall.log`.

## Known Limitations
1. **Lock Screen Overlay:** Because KDE Plasma 6 loads the lock screen from the shell package (`org.kde.plasma.desktop`), `install-lockscreen.sh` copies system shell files alongside our custom `lockscreen/` directory. Re-run `./install.sh` after major Plasma upgrades (e.g., 6.6 → 6.7).
2. **Third-Party Panel Plasmoids:** Floating glass panels rely on optional KDE Store widgets (`Panel Colorizer`, `AndromedaLauncher`). Without them, Plasma gracefully uses standard panels with our color scheme.
3. **Arch Linux Testing:** Arch package names, `zram-generator`, and `/usr/lib/kscreenlocker_greet` paths are implemented and syntax-verified; live execution was verified on Ubuntu 26.04.1 LTS (Plasma 6.6.7 Wayland).
