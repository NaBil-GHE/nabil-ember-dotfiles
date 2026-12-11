# Changelog

All notable changes to **Nabil Ember** are documented in this file.

## [v2.0.0-rc] - 2026-12-11 (Branch: `perf/liquid-glass-optimization`)

### Added
- **Reusable Liquid Glass QML Design System** (`theme/qml/NabilEmber/`): `EmberTokens`, `GlassSurface`, `GlassPill`, `GlassButton`, `GlassProgressBar`, `GlassDivider` (zero `ShaderEffect` / `DropShadow`, visibility-gated animations, `lowResource` mode).
- **Ember Control Center (`nabil.ember.controlcenter`):** Unified lightweight Plasmoid for Wi-Fi (`PlasmaNM`), Bluetooth (`BluezQt`), Audio (`wpctl`), Brightness (`Solid.PowerManagement`), Battery, and System Settings (zero background polling).
- **Ember Launcher (`nabil.ember.launcher`):** Fast Liquid Glass launcher using native `Kicker` (`RecentUsageModel` + `RunnerModel`) with full keyboard navigation and zero extra indexing daemon.
- **Dynamic Theme Engine & Performance Modes (`nabil-os`):**
  - `nabil-os theme <ember|nordic|minimal|ice>` — live theme switching without session restart.
  - `nabil-os perf <balanced|low>` — live Balanced / Low Resource mode switching.
  - `nabil-os status` — active theme, perf mode, RAM, and ZRAM status.
- **Cross-Distro Installer & Rollback:** Ubuntu & Arch Linux detection, separated `scripts/install-deps-ubuntu.sh` & `scripts/install-deps-arch.sh`, `--dry-run`, `--yes`, `--theme=...`, structured install/uninstall logs, dynamic `sync-kwin-rules.sh`, and full cleanup in `uninstall.sh`.
- **Reproducible Benchmarking & Docs:** `scripts/benchmark.sh`, `docs/AUDIT_PHASE1.md`, `docs/BENCHMARK_BASELINE.md`, `docs/DESIGN_SYSTEM.md`, and `docs/DISTRO_SUPPORT.md`.

### Performance Improvements
- Migrated `nabil.sweetneon.hud` from shell polling (`61 ms`/5s) to native `org.kde.ksysguard.sensors` paused when hidden.
- Migrated `nabil.crimson.media` from `qdbus6` polling (`113 ms`/5s) to 100% event-driven `org.kde.plasma.private.mpris` (`Mpris2Model`).
- Switched `nabil.sweetneon.clock` and `LockScreenUi.qml` to minute-aligned timers paused when hidden, and removed `Qt5Compat.GraphicalEffects` `DropShadow` from the lock screen.
- Fixed KPackage `CompactApplet.qml` path traversal in `install-lockscreen.sh`.

## [v1.1.0] - 2026-12-11

### Added
- **Liquid Glass Edition** across the desktop:
  - **Top Bar & Bottom Dock (`Panel Colorizer`):** deeper translucent glass (`52–54%`), softer capsule radii (`20–22px`), and dual specular rim (white glass highlight + Crimson Red `#EF2929` rim).
  - **Lock Screen (`LockScreenUi.qml` & `MainBlock.qml`):** translucent Liquid Glass hero clock card, capsule password input (`radius: 23`) with top specular sheen, and glossy crimson unlock button.
  - **Splash Screen (`CrimsonEmberSplash`):** Liquid Glass specular lens medallion around the center `N` monogram.
  - **GTK3 & GTK4 (`gtk.css`):** subtle Liquid Glass top specular highlight (`inset 0 1px 0`) on headerbars and popovers.

## [v1.0.0] - 2026-12-10

### Added
- **Nabil Ember Palette** (`#151419` Charcoal Black, `#8D080D` Deep Red, `#EF2929` Crimson Red, `#FF651C` Orange Glow) across KDE Plasma 6 (`CrimsonEmber.colors`), GTK3, GTK4, Konsole, Bash prompt (`neonfetch`), and optional VS Code theme.
- **Hybrid Icon Theme** (`CrimsonEmber-Icons`): `Yaru-red-dark` apps & red folders with `breeze-dark` KDE Plasma system tray fallback.
- **Animated Splash Screen** (`CrimsonEmberSplash`) and redesigned **Lock Screen** (top-left hero clock + enlarged glass login box).
- **Custom QML Plasmoids** (optional in `theme/plasmoids/`): `nabil.sweetneon.hud`, `nabil.sweetneon.clock`, and `nabil.crimson.media`.
- **`nabil-os` CLI** (`fetch`, `mode`, `wallpaper`, `splash`, `lock-preview`, `reload`, `backup`, `list`).
- **Portable Installer & Rollback**: `install.sh` (auto-backup + `$HOME` path rewriting + `--with-vscode` / `--with-zram`) and `uninstall.sh`.
- **Performance Optimizations**: snappy `AnimationDurationFactor=0.75`, 4 persistent Virtual Desktops with KWin workspace rules, Thumbnail Grid `Alt+Tab`, lean `KRunner` & `Klipper`, Baloo/Evolution/Discover/Geoclue disabled, and `enable-zram.sh` (`zstd` ZRAM + `vm.swappiness=10`).
- **GitHub Actions CI** (`.github/workflows/validate.yml`) to validate all shell scripts and JSON configs on every push.
