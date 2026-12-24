# Changelog

All notable changes to **Nabil Ember** are documented in this file.

## [v2.4.0] - 2026-12-24

### Added
- **Ember Settings v2:** rebuilt as a controller (`theme/settings/Settings.qml`) plus a pure presentation module (`theme/qml/NabilSettings/`) with Overview, Appearance, Desktop, Widgets, Launcher, Performance, Backup & Restore and About pages.
  - Theme and performance changes stay pending until Apply and are confirmed from `nabil-os ui-state`; failed commands keep the last confirmed value.
  - Launcher page manages launch history and pinned apps and actions, using the installed-application catalog from `theme/settings/launcher_apps.py`.
  - Backup & Restore page creates and restores `nabil-os` snapshots, with an explicit confirmation before restoring.
  - The installed version is read from `theme/settings/VERSION`.
- **Settings preview:** isolated mock-only `SettingsPreview.qml` and `SettingsPreviewWindow.qml`, also embedded in the gallery.
- **Settings tests:** parsing and selection logic, helper scripts and static contracts, controller state machine (needs PySide6) and offscreen smoke tests (need `qml6`), all wired into CI.
- **CI UI job:** Settings controller and offscreen smoke tests run in an Arch container, where a skipped test fails the job.

### Changed
- **Default look:** the shipped KDE colors, icon theme, Konsole profile, GTK icon theme and `neonfetch` palette move from Obsidian Ice to Crimson Ember.
- **GTK and VS Code styling:** shorter GTK 3/4 overrides (no more popover, selection or hover rules) and a retuned VS Code palette.
- **Lock screen:** neutral white highlights replace the ice-blue ones.
- **Default wallpaper:** the abstract `nabil-ember-wallpaper.jpg` is used for the desktop and lock screen.
- **Dock:** the shipped layout pins only the file manager, browser, Konsole and System Settings.

### Fixed
- **Launcher preferences:** reads and writes are locked, and concurrent changes are merged and retried instead of overwritten.
- **HUD:** follows the Low Resource profile reported by `nabil-os ui-state`.

### Removed
- Personal desktop file names and icon positions from the shipped Plasma layout.
- The `P3.png` character wallpaper.

## [v2.3.0] - 2026-12-22

### Added
- **Ember Smart Launcher v2 (`nabil.ember.launcher`, version `2.0.0`):**
  - Added the pure presentation module `theme/qml/NabilLauncher/` (`LauncherPanel`, `LauncherSearchBar`, `LauncherResultItem`, `LauncherCategoryBar`, `LauncherPinnedGrid`) built on `NabilEmber` tokens/components, with an Ember header, prominent search, category filters, bounded pinned grid, recent/frequent chips (clear + enable/disable), ranked lazy results with icons/descriptions/highlighting/badges/shortcut hints, loading/error/empty states, optional confirmation bar and responsive narrow/wide layout.
  - Added `theme/qml/NabilLauncher/launcherSearch.js`: pure `.pragma library` search library with case/diacritic-insensitive token matching, tiered exact/prefix/word/substring/fuzzy ranking, field weights, deterministic tie-breaking, cross-provider deduplication, escaped highlighting and bounded/sanitized pinned/history state.
  - Reworked the launcher Plasmoid `main.qml` into a controller that caches the native `Kicker.RootModel` all-apps model (rebuilt only on Kicker refresh), adds debounced KRunner providers for native Baloo file search and System Settings with local availability probes (unavailable categories stay hidden, locale-independent result classification), allowlisted Ember quick actions (settings, themes, performance, Focus/Gaming, KDE System Settings), optional local launch history tracking only Ember Launcher app launches, and safely persisted pinned apps.
  - Local state is stored as sanitized bounded JSON in `~/.config/nabil-ember-launcherrc` (`[Launcher] state=...` via `kreadconfig6`/`kwriteconfig6` with fallback), with debounced non-overlapping writes, request tokens, malformed-config recovery, removed-app “Unavailable” entries with unpin, and no telemetry/network/external collection.
  - Added isolated mock-only preview `theme/gallery/LauncherPreview.qml` (scenarios: normal, search, actions, no-results, no-files, loading, error, history-off, large; four themes; low-resource mode) embedded in `Gallery.qml`, plus standalone `LauncherPreviewWindow.qml` supporting CLI options, `--smoke`, `--keyboard-smoke` and offscreen screenshots.
- **Launcher tests and benchmarks:** added `tests/launcher_search_test.js` covering normalization, match tiers, ranking, dedupe, highlight escaping, malformed/bounded pinned/history state and latency on synthetic 100/500/1,000-app datasets (local averages about 0.7 / 2.1 / 3.0 ms, p95 under 5 ms); wired into `.github/workflows/validate.yml`.

### Changed
- **Launcher keyboard/accessibility/responsiveness:** autofocus search, Up/Down navigation with selection clamp and scroll-into-view, Enter/Return activation, Escape clear/close/cancel-confirm, Tab/Shift+Tab category cycling, Ctrl+P pin toggle, hover/right-click pinning, duplicate-launch guard, accessible names/roles/focus rings and low-resource motion gating. Browse view stays anchored to the pinned/recent header until navigation moves down.
- **Installer & docs:** `install.sh` bundles `NabilLauncher` (including `launcherSearch.js`) into the Launcher Plasmoid and updates dry-run output; `tests/installer.sh` verifies the deployed/bundled module, launcher metadata version and preview isolation (no live Plasma/Kicker/KRunner/Plasma5Support imports in preview/presentation files). Updated `docs/DESIGN_SYSTEM.md` and `README.md` with launcher v2 architecture, providers, actions, persistence, keyboard controls, performance, benchmark results and preview CLI usage.

## [v2.2.0] - 2026-12-21

### Added
- **Ember Liquid Glass Design System v2 (`theme/qml/NabilEmber/`):**
  - Extended `EmberTokens` with semantic surface levels (compact panel, popup/card, elevated interactive), glass opacity scale, hover/pressed/selected/disabled borders and surfaces, text hierarchy, status colors, semantic typography styles/weights/tracking, spacing, radii, component dimensions, and motion timings. Existing token names remain backward-compatible.
  - Theme preview palettes for `ember`, `nordic`, `minimal`, and `ice` via optional `themeOverride`/`resourceMode` overrides; live Plasma behavior is unchanged when unset.
  - New shared components: `GlassCard`, `GlassSectionHeader`, `GlassStatusIndicator`, `GlassToggle`, `GlassSlider`, `GlassIconButton`.
  - Refined `GlassSurface`, `GlassPill`, `GlassButton`, `EmberCompactButton`, `GlassProgressBar`, and `GlassDivider` with consistent hover/pressed/focus/disabled states, keyboard activation, accessible names/roles, and low-resource motion gating.
- **Standalone Component Gallery (`theme/gallery/Gallery.qml`):** covers palette, typography, all surface levels, controls, sliders/progress/status, focus/disabled states, all four theme variants, and balanced/low-resource modes without requiring a live Plasma session. Deployed to `~/.local/share/nabil-ember/gallery/` and bundled with the shared QML module.
- **Ember Control Center v2 (`nabil.ember.controlcenter`, version `2.0.0`):**
  - Added the pure presentation module `theme/qml/NabilControlCenter/` (`ControlCenterPanel`, `ControlCenterTile`, `ControlCenterThemeCard`) built exclusively on `NabilEmber` tokens/components, with responsive quick tiles (one column below `300 px`), responsive media card, 2×2 narrow theme cards, scroll affordance with focus-following scrolling, keyboard focus rings and accessible names/roles.
  - Reworked the Plasmoid `main.qml` into a hardware/CLI controller: event-driven `Mpris2Model` capability/artwork/status checks, `PlasmaNM` availability, reactive `BluezQt` init handling, Focus/Gaming controls, audio/brightness loading and unavailable states, and confirmed theme/performance changes from `nabil-os ui-state` that preserve the previous state on failed or malformed replies and show errors instead of optimistic UI. Existing debounce timers, request sequencing and visibility-gated work are preserved.
  - Added the isolated mock-only preview `theme/gallery/ControlCenterPreview.qml` (scenarios: normal, no audio, no brightness, no media, loading, command failures, no hardware; four themes; Balanced/Low Resource; NabilEmber-only imports, no live Plasma/BluezQt/MPRIS) embedded in `Gallery.qml`, plus standalone `ControlCenterPreviewWindow.qml` with CLI arguments, smoke mode and offscreen screenshot capture. Added `theme/gallery/preview-art.svg`.
  - Refined shared `GlassIconButton` (`iconName` for Kirigami icons), `GlassSlider` (focus ring) and `GlassStatusIndicator` (`maxTextWidth`).

### Changed
- **Plasmoids & Ember Settings:** incrementally applied the shared tokens and components without layout redesigns or behavior regressions:
  - HUD uses `GlassSectionHeader`, `GlassStatusIndicator`, `GlassCard`, and semantic typography.
  - Clock uses semantic display typography and tracking.
  - Media uses `GlassSectionHeader`, `GlassCard` artwork framing, `GlassStatusIndicator`, and `GlassIconButton` transport controls.
  - Control Center v2 uses the pure `NabilControlCenter` presentation module and shared controls for quick settings, audio/brightness, media transport, theme cards and performance controls, while its Plasmoid remains the hardware/CLI controller.
  - Launcher uses `GlassSectionHeader` and tokenized search/row geometry and typography.
  - Ember Settings imports the shared module, follows the active theme/resource mode, uses `GlassSectionHeader` and `GlassToggle`, and removes hardcoded palette/typography values.
- **Installer & Docs:** `install.sh` bundles `NabilControlCenter` into the Control Center Plasmoid and deploys the preview assets; `tests/installer.sh` verifies the deployed/bundled module, preview imports and absence of live Plasma/BluezQt/MPRIS imports in preview/shared presentation files, in addition to the shared module, Settings/gallery imports and gallery deployment. Updated `docs/DESIGN_SYSTEM.md` and `README.md` with Control Center v2 architecture, preview scenarios/CLI and offscreen screenshot usage.

## [v2.1.0] - 2026-12-21

### Fixed
- **Ember Settings (`theme/settings/Settings.qml`):** replaced the Qt 6.10-only `Row.leftPadding` centering hack in `ActionButton` with an `anchors.centerIn` content item, and aligned the preview clock to the minute.
- **Portable deployment (`scripts/deploy.py`, `install.sh`):** deployed `.config` files no longer keep the author's `/home/nabil-lunix` paths; file URLs are percent-encoded for spaces/non-ASCII home directories, while source configs remain untouched.
- **KWin rule sync (`theme/bin/sync-kwin-rules.sh`):** merges only project-managed rules into the existing `kwinrulesrc`, preserves unrelated rules and comments, reuses stable rule IDs, removes duplicates on reinstall, migrates legacy rule descriptions, and writes atomically; install/uninstall backup and restore the original file.
- **`nabil-os` CLI (`theme/bin/nabil-os`):**
  - `settings` finds `qml6` (`/usr/lib/qt6/bin/qml6`, `qml6`) and reports a missing QML file.
  - `ui-state` and `accent` tolerate a missing `kscreenlockerrc`; wallpaper paths are percent-encoded/decoded (`file://` URLs with spaces now work).
  - Invalid `focus`/`gaming` arguments print usage; `reload`, `splash` and `focus` fail gracefully when required tools or services are unavailable.
  - Required external commands are validated before use; config/state/accent writes are atomic; `backup` stages into a temporary directory and cleans up on failure; `restore` validates snapshots, aborts if the safety backup fails, and reports copy errors.
  - `backup` now includes GTK `colors.css` and `window_decorations.css`; `list` reports when no snapshots exist.
- **Shared QML (`theme/qml/NabilEmber/`):** `GlassButton` disabled buttons ignore clicks and keys, mouse clicks take keyboard focus, and keyboard focus shows a 2px ring; added `EmberCompactButton` for accessible compact controls.
- **Control Center (`nabil.ember.controlcenter`):** volume and brightness writes are debounced (120 ms, flushed on release) instead of spawning one subprocess per drag step; audio has explicit loading/available/unavailable states (detecting missing `wpctl` or audio devices) and disables controls when unavailable; command failures and timeouts are handled asynchronously; request tokens prevent stale replies from overwriting newer user selections; brightness shows "Unavailable" when no backlight is reported.
- **HUD (`nabil.sweetneon.hud`):** missing sensors show `—` instead of `0%`/`0°C`; the quick theme switcher covers all four themes and syncs the active theme.
- **Launcher (`nabil.ember.launcher`):** removed the fragile `TextField` text binding, Escape reliably clears the query, and keyboard selection scrolls into view and clamps when results change.
- **Media (`nabil.crimson.media`):** compact controls are keyboard-accessible `EmberCompactButton` instances with Tab focus, Enter/Return/Space activation, visible focus rings, and disabled states without a controllable player; accessible names and the playing-state icon are preserved.
- **Lock Screen (`theme/lockscreen/LockScreenUi.qml`):** removed the unused deprecated `Qt5Compat.GraphicalEffects` import.
- **Installer & Tests:** `install.sh` rejects Plasma < 6 and verifies the bundled `NabilEmber/qmldir` per Plasmoid; `tests/installer.sh` runs with a home path containing spaces and non-ASCII characters and adds regression coverage for the version check, bundled QML module, portable config rewriting, KWin rule merge/stable IDs/legacy migration/uninstall restore, invalid CLI arguments, missing commands, backup/restore failures, corrupt state fallback, missing `kscreenlockerrc`, encoded wallpaper URLs, GTK backup coverage and snapshot listing.

## [v2.0.0] - 2026-12-11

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
