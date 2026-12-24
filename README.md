# 🔥 Nabil Ember — KDE Plasma 6 Dotfiles

[![Validate Dotfiles](https://github.com/NaBil-GHE/nabil-ember-dotfiles/actions/workflows/validate.yml/badge.svg)](https://github.com/NaBil-GHE/nabil-ember-dotfiles/actions/workflows/validate.yml)
![KDE Plasma 6](https://img.shields.io/badge/KDE_Plasma-6.6-EF2929?style=flat-square&logo=kde&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-Wayland-FF651C?style=flat-square&logo=ubuntu&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-8D080D?style=flat-square)
![Release](https://img.shields.io/badge/Release-v2.4.0-151419?style=flat-square)

A lightweight, dark-ember **KDE Plasma 6** rice for Ubuntu/Linux with unified **Ember Glass** theming, custom QML widgets, animated splash screen, performance optimizations, and a personal CLI (`nabil-os`).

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
./install.sh --dry-run                 # Preview all actions without changing files
./install.sh --with-deps               # Install Ubuntu or Arch optional packages (sudo)
./install.sh --theme=ember             # Choose initial theme: ember, nordic, minimal, ice
./install.sh --with-vscode             # Merge Nabil Ember colors & perf settings into VS Code
./install.sh --with-zram               # Enable zstd ZRAM + vm.swappiness=10 (Ubuntu & Arch)
```
See [docs/DISTRO_SUPPORT.md](docs/DISTRO_SUPPORT.md) for Ubuntu & Arch Linux details.

### ♻️ Easy Rollback
Want your previous KDE desktop back? One command:
```bash
./uninstall.sh
```

---

## 🎨 Color Palette

| Name | Hex | Role |
| --- | --- | --- |
| **Charcoal Black** | `#0D0D11` | Base surfaces, glass panels, terminal & editor background |
| **Deep Red** | `#8D080D` | Secondary accents, shadows, active depth |
| **Crimson Red** | `#FF3547` | Primary accent, focus rings, selection, unlock button |
| **Orange Glow** | `#FF713D` | Hover highlights, active borders, terminal accents |

---

## ✨ Features Included
- **Unified Dark-Ember Look:** KDE `CrimsonEmber` color scheme, `GTK3` & `GTK4` CSS, minimalist `Konsole` (`CrimsonEmber` profile), and `Bash` prompt + `neonfetch`.
- **Hybrid Icons (`CrimsonEmber-Icons`):** `Yaru-red-dark` apps & red folders with full `breeze-dark` KDE Plasma system tray fallback (zero missing icons).
- **Animated Splash Screen (`CrimsonEmberSplash`):** Three ember strokes fade in above a Plasma startup progress indicator.
- **Redesigned Lock Screen:** A light clock and date float over the wallpaper. Interaction dims the background behind the password field.
- **Performance & Low RAM/CPU:**
  - Snappy animations (`AnimationDurationFactor=0.75`), light Blur, 4 persistent Virtual Desktops, Thumbnail Grid `Alt+Tab`, Top-Left Overview Hot Corner.
  - Lean `KRunner` & `Klipper` cache, Baloo indexing disabled, unused Evolution/Discover/Geoclue autostarts disabled, and optional `zstd` ZRAM script (`enable-zram.sh`).
- **Ember Liquid Glass Design System v2** (`theme/qml/NabilEmber/`): semantic surfaces, typography, spacing, status and motion tokens across four theme variants, plus shared accessible components (`GlassSurface`, `GlassCard`, `GlassPill`, `GlassButton`, `GlassIconButton`, `GlassToggle`, `GlassSlider`, `GlassProgressBar`, `GlassSectionHeader`, `GlassStatusIndicator`, `EmberCompactButton`, `GlassDivider`). A standalone component gallery lives in `theme/gallery/Gallery.qml`.
- **5 Custom Lightweight Plasma 6 QML Plasmoids** (built on the shared Liquid Glass tokens, zero background shell polling):
  - `nabil.sweetneon.hud` — Native `KSysGuard` CPU / RAM / Temp / Net HUD (pauses when hidden)
  - `nabil.sweetneon.clock` — Minimalist desktop clock (minute-aligned timer)
  - `nabil.crimson.media` — Event-driven `Mpris2Model` media pill
  - `nabil.ember.controlcenter` — Ember Control Center v2: compact, keyboard-accessible quick settings (Wi-Fi, Bluetooth, Focus Mode, Gaming Mode), audio and brightness with unavailable/failure states, event-driven media card, Ember/Nordic/Minimal/Ice theme cards, Balanced/Low-Resource controls, and battery/system status footer. Presentation lives in the shared `theme/qml/NabilControlCenter/` module while the Plasmoid owns hardware state and commands; no new polling.
  - `nabil.ember.launcher` — Ember Smart Launcher v2 (`2.0.0`): compact, keyboard-first smart search over installed apps, native KDE file search (Baloo via KRunner) and System Settings providers, pinned and recent/frequent apps with local bounded persistence, and allowlisted Ember quick actions (settings, theme, performance, Focus and Gaming modes). Presentation lives in the shared `theme/qml/NabilLauncher/` module plus a pure `launcherSearch.js` ranking/state library while the Plasmoid owns live models, persistence and launch execution; no custom indexer, polling or telemetry.

---

## ⚙️ Ember Settings

Open it with `nabil-os settings`. Pages: Overview, Appearance, Desktop, Widgets,
Launcher, Performance, Backup & Restore and About. Theme and performance changes
apply only when you press Apply, and the app shows what `nabil-os ui-state`
confirms. Restoring a snapshot always asks first.

Preview it with mock data, without touching your session:

```bash
qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/SettingsPreviewWindow.qml -- --scenario=normal --theme=ember
```

Tests (the last two skip without PySide6 or `qml6`):

```bash
node tests/settings_logic_test.js
python3 tests/settings_helpers_test.py
python3 tests/settings_controller_test.py
python3 tests/settings_preview_test.py
```

---

## 🛠️ `nabil-os` CLI

Open a new terminal tab and run:
```bash
nabil-os settings                      # Open Ember Settings
nabil-os accent auto                   # Extract a KDE accent on wallpaper changes
nabil-os accent '#FF713D'              # Save a color for this wallpaper filename
nabil-os accent reset                  # Clear the override and resample
nabil-os accent off                    # Return to the theme accent
nabil-os focus on                      # Use off to end notification inhibition
nabil-os gaming on                     # Use off to restore the previous performance mode
nabil-os status                        # Active theme, performance mode, RAM & ZRAM
nabil-os theme [ember|nordic|minimal|ice]  # Switch theme live (no session restart)
nabil-os perf [balanced|low]           # Switch Balanced / Low Resource mode live
nabil-os wallpaper [list|next|N]       # Switch desktop + lock screen wallpaper live
nabil-os fetch                         # Print system card
nabil-os splash                        # Preview animated splash screen
nabil-os lock-preview                  # Safely preview lock screen (Ubuntu & Arch)
nabil-os reload                        # Safely reload Plasma & KWin via systemd
nabil-os backup [name]                 # Save a fresh snapshot backup
nabil-os list                          # List complete snapshots
nabil-os restore NAME                  # Back up current files, then overlay a snapshot
```

CLI commands validate arguments and required tools (for example `wpctl`,
`kde-inhibit`, `ksplashqml` or a QML runtime) and report failures instead of
failing silently. In v2.1, Control Center sliders debounce hardware writes
until you stop dragging, show loading/unavailable states when audio or
brightness hardware is missing, and ignore stale async replies; the HUD/Control
Center sync the active theme and performance mode from `nabil-os ui-state` when
opened. In v2.2, Control Center distinguishes unavailable hardware, loading and
command failures, preserves previous state when a theme/performance command
cannot be confirmed, keeps media actions capability-checked, and suspends work
while closed. The compact Media pill controls are keyboard accessible (Tab,
Enter, Return, Space) with visible focus rings, and the installer merges project
KWin rules without overwriting unrelated rules. Ember Smart Launcher v2 caches
the native KDE app model, runs KRunner file/settings queries only while open
with a short debounce, hides unavailable providers, executes only fixed
allowlisted Ember actions, and keeps pinned/recent state local with bounded
sanitized storage.

---

## Ember Glass

Both panels are 48 px tall and fit their contents. The top panel sits at the right edge and auto-hides and the dock dodges windows. The resource monitor is available through Add Widgets.
Plasma controls the actual spacing and rounding. Do Not Disturb hides the custom
clock, media pill and sensor readouts. Gaming selects reduced effects until
turned off. These modes are manual.

Ember Settings needs Qt 6 QML and Plasma 5 Support for Qt 6. Automatic accents
need Pillow. Install the optional packages with `./install.sh --with-deps`, or
install `qml-qt6 python3-pil` on Ubuntu or `qt6-declarative python-pillow` on Arch.
The accent follows wallpapers selected with `nabil-os wallpaper` or Ember Settings.
It affects the Plasma highlight and widgets that use it. GTK and editor colors
stay tied to their own styles.

Preview the design system without touching your Plasma session:

```bash
qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml theme/gallery/Gallery.qml
```

The gallery switches between Ember, Obsidian Ice, Nordic and Minimal, and between
balanced and low-resource motion. See [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md)
for tokens, component states and accessibility rules.

The gallery also embeds an isolated **Control Center v2 preview** with mock-only
state (normal, no audio, no brightness, no media, loading, command failures and
no hardware). For a standalone preview or offscreen screenshot:

```bash
qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/ControlCenterPreviewWindow.qml -- --scenario=normal --theme=ember

QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde \
  qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/ControlCenterPreviewWindow.qml -- \
  --scenario=failures --theme=nordic --no-controls \
  --screenshot=/tmp/control-center-preview.png
```

The preview never loads the live Plasmoid or touches audio, brightness, network,
Bluetooth or session settings. Options include `--scenario=`, `--theme=`,
`--low-resource`, `--no-controls`, `--panel-width=`, `--panel-height=`, `--width=`,
`--height=`, `--smoke` and `--screenshot=`; panel width is minimum `240 px`.

The gallery also embeds an isolated **Ember Smart Launcher v2 preview** with
mock fixtures for pinned/recent apps, ranked search results, actions, files,
settings, loading/error/empty states and a large list. Preview actions never
launch apps or run shell commands. For a standalone preview, keyboard smoke
check or offscreen screenshot:

```bash
qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/LauncherPreviewWindow.qml -- --scenario=normal --theme=ember

QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde \
  qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/LauncherPreviewWindow.qml -- --smoke --scenario=actions

QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde \
  qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/LauncherPreviewWindow.qml -- --keyboard-smoke

QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde \
  qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/LauncherPreviewWindow.qml -- \
  --scenario=search --theme=nordic --no-controls \
  --screenshot=/tmp/launcher-preview.png
```

Scenarios: `normal`, `search`, `actions`, `no-results`, `no-files`, `loading`,
`error`, `history-off`, `large`. Options include `--scenario=`, `--theme=`,
`--low-resource`, `--no-controls`, `--panel-width=`, `--panel-height=`, `--width=`,
`--height=`, `--smoke`, `--keyboard-smoke` and `--screenshot=`.

Launcher search and state logic are tested directly in Node (no QML needed):

```bash
node tests/launcher_search_test.js
```

It validates matching, ranking, deduplication, highlighting, bounded/malformed
pinned/history state and benchmarks search latency on synthetic 100, 500 and
1,000 app datasets (local average ~0.7 / 2.1 / 3.0 ms). Launcher keyboard
controls are Up/Down, Enter/Return, Escape, Tab/Shift+Tab and Ctrl+P; pinned
apps and optional launch history are stored locally in
`~/.config/nabil-ember-launcherrc` and can be cleared or disabled from the
panel.

## Backups and recovery

The installer tracks individual files and asset directories in
`~/.nabil-ember-backup/manifest.json`. Reinstalling keeps the originals from
the first deployment. Uninstall restores those originals and removes newly
installed paths. Save later edits to managed files separately before uninstalling,
including VS Code settings if you used `--with-vscode`. Legacy backups can
restore only the files they actually saved. An upgrade records the files present
at upgrade time.

`nabil-os backup NAME` saves selected KDE and GTK settings, autostart entries,
icons, Plasma assets, Konsole profiles, helper scripts and wallpapers under
`${XDG_STATE_HOME:-~/.local/state}/nabil-ember/snapshots`. Set `NABIL_BACKUP_DIR`
to change the location. Use a unique name and allow space for the asset folders.
Only restore trusted local snapshots. Restore merges saved files into your home
directory, keeps unrelated files, and saves a fresh snapshot first. Log out and
back in afterward. Older snapshots without a completion marker are excluded
from the list. VS Code and system settings are outside these CLI snapshots.

With `--with-zram`, uninstall uses sudo to remove unchanged Nabil Ember
drop-ins. Reboot to reload system defaults. Installed packages remain installed.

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
- Fonts: Ubuntu Sans and JetBrains Mono. Konsole prefers the Nerd Font variant and falls back to Hack or Monospace.
- The installer keeps AndromedaLauncher and KdeControlStation when installed. Plasma Kickoff provides session actions on systems without AndromedaLauncher. Panel Colorizer is optional.
