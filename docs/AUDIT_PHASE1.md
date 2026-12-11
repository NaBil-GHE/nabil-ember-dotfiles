# Phase 1 — Technical Repository Audit (`Nabil Ember`)

- **Branch:** `perf/liquid-glass-optimization`
- **Base Commit:** `8cb999d` (`main`)
- **Audit Environment:** Ubuntu 26.04.1 LTS (Wayland), KDE Plasma `6.6.7`, KWin `6.6.7`, Intel Core i5-1135G7 (8 threads), `6.9 GiB` usable RAM (`8 GB` class laptop).

---

## 1. Repository Inventory

| Path | Size | Role |
| --- | --- | --- |
| `install.sh` / `uninstall.sh` | ~6 KB | Deployment & rollback scripts |
| `theme/config/` | 196 KB | KDE Plasma, KWin, Konsole, KRunner, Klipper, Dolphin, Baloo, Bash prompt |
| `theme/plasmoids/` | 84 KB | 3 custom QML Plasmoids (`nabil.sweetneon.hud`, `nabil.sweetneon.clock`, `nabil.crimson.media`) |
| `theme/lockscreen/` | 72 KB | Plasma 6 shell lockscreen QML overlay |
| `theme/look-and-feel/CrimsonEmberSplash/` | 28 KB | Animated QML splash screen |
| `theme/icons/` | 36 KB | Hybrid icon themes (`CrimsonEmber-Icons`, `ObsidianIce-Icons`) |
| `theme/color-schemes/` & `theme/konsole/` | 32 KB | KDE & Konsole color schemes/profiles |
| `theme/gtk-3.0/` & `theme/gtk-4.0/` | 40 KB | GTK3/GTK4 Liquid Glass CSS & settings |
| `theme/bin/` | 28 KB | `nabil-os`, `sweet-mode-switch.sh`, `crimson-media.sh`, `enable-zram.sh`, `install-lockscreen.sh` |
| `theme/wallpapers/` | 2.0 MB | `P3.png`, `nabil-ember-wallpaper.jpg` |
| `archive/` | 2.7 MB | Historical backups (`original-2026-12-09`, `sweet-neon-2.0`, `legacy-sep-25`) |

---

## 2. Critical Findings by Area

### A. Performance & Resource Issues (QML / Subprocesses / Compositor)
1. **Subprocess-polling Plasmoids (`Plasma5Support.DataSource` with `engine: "executable"`):**
   - `theme/plasmoids/nabil.sweetneon.hud/contents/ui/main.qml`: forks `sweet-mode-switch.sh stats` every `5000ms` **even when hidden/collapsed**, spawning `bash`, `awk`, `ip route`, and `cat` continuously. Native `org.kde.ksysguard.sensors` is available on the system and avoids shell forks entirely.
   - `theme/plasmoids/nabil.crimson.media/contents/ui/main.qml`: forks `crimson-media.sh status` (`qdbus6` + `awk`) every `5000ms` **even when no media player is running**. Native event-driven `org.kde.plasma.private.mpris` (`Mpris2Model`) is available on the system and eliminates polling completely.
   - `theme/plasmoids/nabil.sweetneon.clock/contents/ui/main.qml`: runs a `15000ms` `Timer` unconditionally (does not pause when hidden/screen-locked) and redraws full greeting/date bindings on every tick rather than only on minute change.
2. **Lock Screen (`theme/lockscreen/LockScreenUi.qml`):**
   - Uses `Timer { interval: 1000; running: true }` continuously to pulse the colon (`:`), triggering a `250ms` `NumberAnimation` every second **even when `clock.visible` is false or the display is off**.
   - Imports `Qt5Compat.GraphicalEffects` (`DropShadow`), which introduces an offscreen texture pass on top of the custom Liquid Glass card.
   - `MainBlock.qml` uses `PlasmaComponents3.Button` + custom `Rectangle` specular overlay cleanly, but duplicates hex colors/radii instead of shared design tokens.
3. **Splash Screen (`theme/look-and-feel/CrimsonEmberSplash/contents/splash/Splash.qml`):**
   - Runs 3 infinite animations (`SequentialAnimation` on ambient glow + 2 `RotationAnimator` on `Canvas` items). Acceptable briefly during boot, but should stop animations when `root.stage >= 5` / hidden and avoid redundant `Canvas` repaints.
4. **Duplicated Styles & Visual Identity Drift:**
   - **Identity drift:** Recent `ObsidianIce` changes (`#0D1117`, `#38BDF8`, `#60A5FA`) overwrote `theme/config/kdeglobals`, `theme/config/plasma-org.kde.plasma.desktop-appletsrc`, `theme/lockscreen/*`, `theme/look-and-feel/CrimsonEmberSplash/*`, `theme/gtk-3.0/gtk.css`, `theme/gtk-4.0/gtk.css`, `theme/config/sweet-neon-prompt.sh`, and `theme/vscode/settings.json`, while `theme/plasmoids/*` still use **Nabil Ember** (`#151419`, `#8D080D`, `#EF2929`, `#FF651C`).
   - **No shared QML design system:** Every QML file hardcodes colors, radii (`14`, `18`, `20`, `22`, `23`, `26`), opacities, and font families (`Ubuntu Sans`, `Hack`).

### B. Native KDE Plasma 6 Modules Verified Available (Zero New Dependencies)
All required event-driven QML modules are already present in `/usr/lib/x86_64-linux-gnu/qt6/qml/`:
- `org.kde.ksysguard.sensors` (HUD sensors — Phase 5)
- `org.kde.plasma.private.mpris` (Event-driven MPRIS2 — Phase 5)
- `org.kde.plasma.networkmanagement` (Wi-Fi — Phase 6 Control Center)
- `org.kde.bluezqt` (Bluetooth — Phase 6 Control Center)
- `org.kde.plasma.private.volume` (Audio — Phase 6 Control Center)
- `org.kde.plasma.private.kicker` & `org.kde.milou` (App & KRunner search — Phase 7 Launcher)

### C. Installer, Uninstaller, CLI & Cross-Distro (Ubuntu / Arch) Gaps
1. **No distro detection & Ubuntu-only assumptions:**
   - `theme/bin/enable-zram.sh` hardcodes `sudo apt-get update` / `sudo apt-get install -y systemd-zram-generator` (fails on Arch Linux, where `pacman -S --needed zram-generator` is required).
   - `theme/bin/nabil-os` line 75 hardcodes `/usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet` (on Arch Linux the path is `/usr/lib/kscreenlocker_greet`).
   - `theme/icons/CrimsonEmber-Icons/index.theme` & `ObsidianIce-Icons/index.theme` inherit Ubuntu-only `Yaru-red-dark` / `Yaru-blue-dark` without checking availability (safe due to `breeze-dark` fallback, but should be documented/verified).
2. **Destructive / non-selective config copy in `install.sh`:**
   - `cp -a "$THEME_DIR/config/"* "$HOME/.config/"` unconditionally overwrites the user's `kglobalshortcutsrc`, `dolphinrc`, `kwinrc`, `kwinrulesrc`, and `plasma-org.kde.plasma.desktop-appletsrc` without confirmation, dry-run, or selective merge.
   - `kwinrulesrc` embeds machine-specific Virtual Desktop UUIDs (`bb1d58dd-...`) that will **not** match another user's KWin desktop UUIDs!
3. **Hardcoded `/home/nabil-lunix` paths in repo files:**
   - Present in `nabil.sweetneon.hud/contents/ui/main.qml`, `nabil.crimson.media/contents/ui/main.qml`, `kscreenlockerrc`, `plasmarc`, and `plasma-org.kde.plasma.desktop-appletsrc`. `install.sh` patches them with `sed`, which is brittle if files are copied manually or restored via `theme/restore.sh` (which currently does **not** rewrite `/home/nabil-lunix`).
4. **Missing installer reliability features:**
   - No dependency checks (`plasmashell`, `kwriteconfig6`, `qdbus6`, `python3`, `systemctl`).
   - No structured installation log file (e.g., `~/.local/state/nabil-ember/install.log`).
   - No confirmation prompt before overwriting existing KDE configs (unless `--yes` / non-interactive flag is passed).
   - `uninstall.sh` does not remove `~/.bashrc` hook, installed plasmoids, splash screen, color schemes, icons, or `~/.local/bin/` helpers, nor does it handle missing backup cleanly beyond exiting.
5. **Theme Engine & Performance Modes missing:**
   - `nabil-os mode` currently only calls `sweet-mode-switch.sh` (which switches KDE color scheme, icon theme, and Konsole profile, but does **not** update Panel Colorizer glass colors, GTK3/4 CSS, Lock Screen/Splash tokens, or support `Minimal` mode or `Balanced` / `Low Resource` performance modes).

---

## 3. Proposed Phase Roadmap Summary (Phases 2–10)
- **Phase 2:** Build reproducible benchmark script (`scripts/benchmark.sh`) and capture baseline measurements (idle RAM/CPU, `plasmashell` & `kwin_wayland` RSS/CPU, per-widget overhead, startup time).
- **Phase 3:** Fix immediate performance bugs (lockscreen 1s timer & `DropShadow`, splash cleanup, `kwinrulesrc` UUID portability, eliminate unnecessary redraws).
- **Phase 4:** Create shared QML Liquid Glass design system (`EmberTheme.qml`, `GlassSurface.qml`, `GlassPill.qml`, `GlassButton.qml`) anchored to Nabil Ember (`#151419`, `#8D080D`, `#EF2929`, `#FF651C`).
- **Phase 5:** Refactor `nabil.sweetneon.hud` (KSysGuard sensors, pause when hidden), `nabil.sweetneon.clock` (minute-aligned updates), and `nabil.crimson.media` (event-driven `Mpris2Model`).
- **Phase 6:** Implement lightweight `Ember Control Center` Plasmoid using native KDE modules (Wi-Fi, Bluetooth, Audio, Brightness, Battery, Settings).
- **Phase 7:** Implement lightweight `Ember Launcher` Plasmoid using `Kicker` / `Milou` (keyboard nav, fast search, recent apps, no extra indexer).
- **Phase 8:** Implement Dynamic Theme Engine (`Ember`, `Nordic`, `Minimal`) and Performance Modes (`Balanced`, `Low Resource`) via `nabil-os` without restarting the session where possible.
- **Phase 9:** Refactor `install.sh` & `uninstall.sh` with Ubuntu/Arch distro detection, dependency checks, confirmation prompts, full rollback, and install logging.
- **Phase 10:** End-to-end tests, final before/after benchmark comparison, Ubuntu & Arch documentation, and README update.
