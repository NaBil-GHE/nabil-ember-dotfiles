# Changelog

All notable changes to **Nabil Ember** are documented in this file.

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
