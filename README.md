# Nabil Ember — KDE Plasma 6 Dotfiles & Custom Plasmoids

A cohesive dark-ember **KDE Plasma 6.6** desktop setup on Ubuntu, featuring custom QML Plasmoids, a redesigned Lock Screen, animated Splash Screen, unified GTK3/GTK4/VS Code/Konsole theming, KWin workspace rules, and a personal CLI (`nabil-os`).

## Palette

| Name | Hex | Role |
| --- | --- | --- |
| **Charcoal Black** | `#151419` | Base surface, glass panels, terminal & editor background |
| **Deep Red** | `#8D080D` | Secondary accents, shadows, active depth |
| **Crimson Red** | `#EF2929` | Primary accent, focus rings, selection, unlock button |
| **Orange Glow** | `#FF651C` | Hover highlights, CPU/clock accents, active borders |

## What's Included
- **3 Custom Plasma 6 QML Plasmoids:**
  - `nabil.sweetneon.hud` — Top-bar CPU %, RAM %, CPU Temp (`°C`), live Wi-Fi ↓/↑ speed & quick mode switcher (`Nabil Ember` / `Nordic Focus`)
  - `nabil.sweetneon.clock` — Minimalist desktop clock with time-based greeting & live laptop battery bar
  - `nabil.crimson.media` — Compact MPRIS2 media pill for the Top Bar
- **Redesigned Lock Screen:** Top-left `NABIL EMBER` hero clock card + enlarged glass password box & crimson unlock button
- **Animated Splash Screen:** `CrimsonEmberSplash` (`NABIL EMBER` dual counter-rotating crimson/orange arcs)
- **Hybrid Icon Theme:** `CrimsonEmber-Icons` (`Yaru-red-dark` apps & red folders + `breeze-dark` KDE system icons fallback)
- **Unified Styling:** `CrimsonEmber.colors` (KDE), `GTK3` & `GTK4` CSS, `Konsole` profile, `Bash` prompt + `neonfetch`, `VS Code` workbench theme, and `AndromedaLauncher` crimson glow
- **KWin Power-User Setup:** 4 persistent Virtual Desktops, Thumbnail Grid `Alt+Tab`, Top-Left Overview Hot Corner, Magic Lamp, Centered placement, Blur + 92% inactive translucency, and auto-workspace rules (`Brave → 1`, `VS Code → 2`, `Telegram/Discord → 4`)

## Quick Install
```bash
git clone https://github.com/NaBil-GHE/nabil-ember-dotfiles.git ~/KDE-Backup
cd ~/KDE-Backup
./install.sh
```

## `nabil-os` CLI
```bash
nabil-os help               # Show all commands
nabil-os fetch              # Print Nabil Ember system card
nabil-os mode ember         # Activate Nabil Ember mode
nabil-os mode nordic        # Activate Nordic Focus mode
nabil-os wallpaper          # List wallpapers in ~/Pictures/Wallpapers
nabil-os wallpaper next     # Cycle desktop + lock screen wallpaper live
nabil-os splash             # Preview animated splash screen
nabil-os lock-preview       # Safely preview redesigned lock screen
nabil-os reload             # Safely reload Plasma & KWin via systemd
nabil-os backup [name]      # Save a full snapshot in ~/KDE-Backup
nabil-os list               # List saved snapshots
```

## Keyboard Shortcuts
| Shortcut | Action |
| --- | --- |
| `Win + 1..4` | Switch Virtual Desktop 1–4 |
| `Win + Ctrl + 1..4` | Move Active Window to Desktop 1–4 |
| `Win + Enter` | Open Konsole |
| `Win + Q` | Close Active Window |
| `Win + Space` | Open Centered KRunner |
| `Alt + Tab` | Thumbnail Grid Window Switcher |
| Top-Left Corner | KWin Overview |

## Snapshots
- `crimson-ember-2026-12-09/` — Latest **Nabil Ember** setup
- `sweet-neon-2.0-2026-12-09/` — **Sweet Neon 2.0** snapshot
- `backup-2026-12-09_18-20-17/` — Original backup before customization
