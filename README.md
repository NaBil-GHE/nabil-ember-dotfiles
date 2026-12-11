# 🔥 Nabil Ember — KDE Plasma 6 Dotfiles

[![Validate Dotfiles](https://github.com/NaBil-GHE/nabil-ember-dotfiles/actions/workflows/validate.yml/badge.svg)](https://github.com/NaBil-GHE/nabil-ember-dotfiles/actions/workflows/validate.yml)
![KDE Plasma 6](https://img.shields.io/badge/KDE_Plasma-6.6-EF2929?style=flat-square&logo=kde&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-Wayland-FF651C?style=flat-square&logo=ubuntu&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-8D080D?style=flat-square)
![Release](https://img.shields.io/badge/Release-v1.1.0_Liquid_Glass-151419?style=flat-square)

A lightweight, dark-ember **KDE Plasma 6** rice for Ubuntu/Linux with unified **Charcoal Black + Crimson Red + Orange Glow** theming, custom QML widgets, animated splash screen, performance optimizations, and a personal CLI (`nabil-os`).

---

## ⚡ Quick Install (30 seconds)

The installer **automatically backs up your current KDE setup** to `~/.nabil-ember-backup/` and adapts all paths to your username.

```bash
git clone https://github.com/NaBil-GHE/nabil-ember-dotfiles.git ~/nabil-ember-dotfiles
cd ~/nabil-ember-dotfiles
./install.sh
```

### Optional Extras
```bash
./install.sh --with-vscode   # Also merge Nabil Ember colors & perf settings into VS Code
./install.sh --with-zram     # Also enable zstd ZRAM + vm.swappiness=10 (asks for sudo)
```

### ♻️ Easy Rollback
Want your previous KDE desktop back? One command:
```bash
./uninstall.sh
```

---

## 🎨 Color Palette

| Name | Hex | Role |
| --- | --- | --- |
| **Charcoal Black** | `#151419` | Base surfaces, glass panels, terminal & editor background |
| **Deep Red** | `#8D080D` | Secondary accents, shadows, active depth |
| **Crimson Red** | `#EF2929` | Primary accent, focus rings, selection, unlock button |
| **Orange Glow** | `#FF651C` | Hover highlights, active borders, terminal accents |

---

## ✨ Features Included
- **Unified Dark-Ember Look:** KDE `CrimsonEmber` color scheme, `GTK3` & `GTK4` CSS, minimalist `Konsole` (`CrimsonEmber` profile), and `Bash` prompt + `neonfetch`.
- **Hybrid Icons (`CrimsonEmber-Icons`):** `Yaru-red-dark` apps & red folders with full `breeze-dark` KDE Plasma system tray fallback (zero missing icons).
- **Animated Splash Screen (`CrimsonEmberSplash`):** Dual counter-rotating crimson/orange neon rings.
- **Redesigned Lock Screen:** Top-left `NABIL EMBER` hero clock card + enlarged glass password box & crimson unlock button.
- **Performance & Low RAM/CPU:**
  - Snappy animations (`AnimationDurationFactor=0.75`), light Blur, 4 persistent Virtual Desktops, Thumbnail Grid `Alt+Tab`, Top-Left Overview Hot Corner.
  - Lean `KRunner` & `Klipper` cache, Baloo indexing disabled, unused Evolution/Discover/Geoclue autostarts disabled, and optional `zstd` ZRAM script (`enable-zram.sh`).
- **Optional Custom QML Plasmoids** (included in `theme/plasmoids/` if you want to add them via *Edit Mode*):
  - `nabil.sweetneon.hud` (CPU / RAM / Temp / Net HUD + Mode Switcher)
  - `nabil.sweetneon.clock` (Minimalist desktop clock)
  - `nabil.crimson.media` (MPRIS2 media pill)

---

## 🛠️ `nabil-os` CLI

Open a new terminal tab and run:
```bash
nabil-os help               # Show all commands
nabil-os fetch              # Print Nabil Ember system card
nabil-os mode ember         # Activate Nabil Ember mode
nabil-os mode nordic        # Activate Nordic Focus mode
nabil-os wallpaper          # List wallpapers in ~/Pictures/Wallpapers
nabil-os wallpaper next     # Switch desktop + lock screen wallpaper live
nabil-os splash             # Preview animated splash screen
nabil-os lock-preview       # Safely preview lock screen
nabil-os reload             # Safely reload Plasma & KWin via systemd
nabil-os backup [name]      # Save a fresh snapshot backup
nabil-os list               # List saved snapshots
```

---

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `Win + 1..4` | Switch Virtual Desktop 1–4 |
| `Win + Ctrl + 1..4` | Move Active Window to Desktop 1–4 |
| `Win + Enter` | Open Konsole |
| `Win + Q` | Close Active Window |
| `Win + Space` | Open Centered KRunner |
| `Alt + Tab` | Thumbnail Grid Window Switcher |
| `Ctrl + Shift + M` | Toggle Konsole Menu Bar |
| Top-Left Corner | KWin Overview |

---

## 📁 Repository Structure

```text
nabil-ember-dotfiles/
├── install.sh       # One-command portable installer (auto-backups your KDE first)
├── uninstall.sh     # One-command restore to your pre-install KDE setup
├── README.md
├── LICENSE
├── theme/           # Clean active Nabil Ember configs, icons, splash, lockscreen & CLI
└── archive/         # Historical personal snapshots (original, sweet-neon-2.0, legacy)
```

---

## 🔒 Lock Screen Note
In Plasma 6 the lock screen belongs to the *shell* package, so `install.sh` builds a small **user-level overlay** in `~/.local/share/plasma/shells/org.kde.plasma.desktop/` (symlinks to the system shell + our `lockscreen/` folder). It never replaces the shell itself. After a major Plasma upgrade, re-run `./install.sh` to refresh it. Preview safely with `nabil-os lock-preview`.

## 📋 Requirements
- **KDE Plasma 6** (tested on Ubuntu + Plasma 6.6.7 Wayland)
- Fonts: `Ubuntu Sans` & `Hack` (standard on Ubuntu; falls back gracefully on other distros)
- Optional Plasmoids for glass floating panels: `Panel Colorizer`, `AndromedaLauncher`, `KdeControlStation`
