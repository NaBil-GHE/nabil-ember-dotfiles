# Nabil Ember — KDE Plasma 6 Setup & Backups

Custom **KDE Plasma 6.6** rice built on Ubuntu with the **Nabil Ember** palette:

| Color | Hex |
| --- | --- |
| Charcoal Black | `#151419` |
| Deep Red | `#8D080D` |
| Crimson Red | `#EF2929` |
| Orange Glow | `#FF651C` |

## Highlights
- **Custom Plasmoids (Plasma 6 QML):**
  - `nabil.sweetneon.hud` — Live CPU %, RAM %, CPU Temp (°C), Network ↓/↑ speed & quick mode switcher
  - `nabil.sweetneon.clock` — Minimalist desktop clock with time-based greeting & laptop battery bar
  - `nabil.crimson.media` — MPRIS2 media pill for the Top Bar
- **Splash Screen:** `CrimsonEmberSplash` (`NABIL EMBER` dual rotating neon rings)
- **Icons:** `CrimsonEmber-Icons` (`Yaru-red-dark` + `breeze-dark` KDE fallback)
- **Typography:** `Ubuntu Sans` (UI) + `Hack` (Monospace / Konsole)
- **Power-User Shortcuts:**
  - `Win + 1..4` — Switch Virtual Desktop
  - `Win + Ctrl + 1..4` — Move Window to Desktop
  - `Win + Enter` — Konsole
  - `Win + Q` — Close Window
  - `Win + Space` — Centered KRunner
  - Top-Left Hot Corner — Overview

## `nabil-os` CLI
```bash
nabil-os help          # Show all commands
nabil-os fetch         # Display Nabil Ember system card
nabil-os mode ember    # Activate Nabil Ember mode
nabil-os mode nordic   # Activate Nordic Focus mode
nabil-os splash        # Preview animated splash screen
nabil-os reload        # Safely reload Plasma & KWin via systemd
nabil-os backup [name] # Create a full snapshot backup
nabil-os list          # List saved snapshots
```

## Snapshots
- `crimson-ember-2026-12-09/` — Full **Nabil Ember** setup (`./crimson-ember-2026-12-09/restore.sh`)
- `sweet-neon-2.0-2026-12-09/` — **Sweet Neon 2.0** setup (`./sweet-neon-2.0-2026-12-09/restore.sh`)
- `backup-2026-12-09_18-20-17/` — Original setup before modifications (`./backup-2026-12-09_18-20-17/restore.sh`)
