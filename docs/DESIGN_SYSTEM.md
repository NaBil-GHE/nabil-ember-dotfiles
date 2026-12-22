# Nabil Ember — Ember Liquid Glass Design System v2

Shared, lightweight Qt Quick 6 design tokens and reusable components located in
`theme/qml/NabilEmber/`. The standalone component gallery lives in
`theme/gallery/Gallery.qml`.

## Design Principles
- **Obsidian glass, restrained accent:** dark charcoal base (`#0D0D11`), deep red
  (`#8D080D`), crimson accent (`#FF3547`), and orange glow highlights (`#FF713D`).
  No generic cyberpunk gradients, heavy shadows, or excessive neon.
- **Three surface levels:**
  - **Level 1** — compact panel/pill surfaces (`surfaceLevel1`).
  - **Level 2** — popup/card surfaces (`surfaceLevel2`).
  - **Level 3** — elevated interactive surfaces (`surfaceLevel3`).
- **Lightweight depth:** a single translucent fill, a thin `1px` rim, and an optional
  lightweight vertical specular gradient (`GlassSurface`). Zero `ShaderEffect`,
  zero `DropShadow`, zero extra blur passes.
- **Restrained motion:** short interaction feedback (80–180 ms) and visibility-gated
  transitions. No continuous decorative animations. All nonessential motion is
  disabled when `EmberTokens.lowResource` is true (reduced-motion setting or
  `nabil-os perf low`).
- **Accessible by default:** interactive components expose keyboard activation
  (Enter/Return/Space), a visible 2px focus ring, disabled states, and accessible
  names/roles.
- Kirigami supplies the live Plasma highlight color and reduced-motion setting.

## Core Tokens (`EmberTokens`)
All existing token names are preserved; new semantic aliases are additive.

### Palette & Theme Variants
- **Core:** `charcoal`, `deepRed`, `crimson`, `orangeGlow`
- **Semantic accents:** `accent`, `accentHover`, `accentPressed`, `accentSubtle`
- **Themes:** `ember`, `nordic`, `minimal`, `ice`. The standalone gallery and Ember
  Settings preview/apply a theme through `themeOverride`; live Plasma keeps the
  existing Kirigami-driven behavior when the override is empty.
- **Status:** `statusOk`, `statusWarn`, `statusDanger`, `statusInfo`,
  `statusHighlight`, `statusNeutral`, plus `statusColor(name)`.

### Surfaces, Borders & Text
- **Backgrounds/surfaces:** `backgroundBase`, `backgroundInset`, `surfaceGlass`,
  `surfacePanel`, `surfaceCard`, `surfaceTrack`, `surfaceHover`, `surfacePressed`,
  `surfaceActive`, `surfaceSelected`, `surfaceDisabled`, `surfaceLevel1/2/3`,
  `surfaceElevated`
- **Glass opacity scale:** `glassOpacityCompact`, `glassOpacityPopup`,
  `glassOpacityElevated`
- **Borders:** `borderSubtle`, `borderRim`, `borderHover`, `borderActive`,
  `borderFocus`, `borderDisabled`, plus `specularTop/Mid/Edge`
- **Text hierarchy:** `textPrimary`, `textSecondary`, `textMuted`, `textDisabled`,
  `textInverse`, `textAccent`, `textDanger`

### Typography, Spacing & Dimensions
- **Fonts:** `fontUi` (`Ubuntu Sans`), `fontMono` (`JetBrains Mono`)
- **Sizes:** `textXs` (`10`) through `text2xl` (`28`)
- **Semantic styles:** `typeDisplay`, `typeHeading`, `typeTitle`, `typeBody`,
  `typeCaption`, `typeMetric`, `typeMetricCompact`, weights `weightLight` through
  `weightBold`, and tracking `trackingTight/Normal/Wide`
- **Spacing & radii:** `spaceXs/Sm/Md/Lg/Xl/2xl` (`4/8/12/16/24/32`),
  `radiusXs/Sm/Md/Lg/Xl/Pill`
- **Component dimensions:** `borderWidth`, `focusRingWidth`, `controlHeightCompact`,
  `controlHeight`, `controlHeightLarge`, `iconButtonSize`, `pillHeight`,
  `popupPadding`, `cardPadding`, `sectionSpacing`, `sliderTrackHeight`,
  `sliderHandleSize`, `progressHeight`, `toggleWidth/Height/KnobSize`,
  `statusDotSize`
- **Motion:** `animFast` (`120`), `animNormal` (`180`), `animSlow` (`240`),
  `animPress` (`80`) — all become `0` in low-resource mode.

## Components
| Component | Purpose |
| --- | --- |
| `EmberTokens` | Singleton design tokens (colors, themes, spacing, radii, typography, dimensions, motion) |
| `GlassSurface` | Base translucent surface with level, rim, hover/pressed/selected/focus/disabled states and optional specular sheen |
| `GlassCard` | Level 2 popup/card surface with shared glass defaults |
| `GlassPill` | Compact panel pill with hover/active/pressed border transition |
| `GlassButton` | Standard button with active/compact variants, hover/pressed/focus/disabled states, keyboard activation and accessible name |
| `GlassIconButton` | Circular icon-only button for transport/toolbar actions with accessible name and keyboard focus |
| `GlassToggle` | Stateless, keyboard-accessible switch (`checked` owned by parent, emits `toggled(bool)`) |
| `GlassSlider` | Themed `QQC2.Slider` with tokenized track/handle, focus ring, disabled state and accessible name |
| `EmberCompactButton` | Lightweight compact button for pill/toolbar controls with focus, activation and disabled state |
| `GlassProgressBar` | Horizontal progress bar with Deep Red → Crimson/Orange fill, accessible role and name |
| `GlassSectionHeader` | Shared section/display heading with optional caption, uppercase/accent variants and tracking |
| `GlassStatusIndicator` | Status dot + monospace metric/label using semantic status colors |
| `GlassDivider` | Subtle `1px` ember separator (horizontal or vertical) |

## Applying the System
The five Plasmoids and Ember Settings consume these tokens/components incrementally
without layout redesigns:
- **HUD:** `GlassSectionHeader`, `GlassStatusIndicator`, `GlassCard`, typography tokens.
- **Clock:** display typography tokens and tracking.
- **Media:** `GlassSectionHeader`, `GlassCard` artwork frame, `GlassStatusIndicator`,
  `GlassIconButton` transport controls.
- **Control Center v2:** a presentation-only `NabilControlCenter` module
  (`ControlCenterPanel`, `ControlCenterTile`, `ControlCenterThemeCard`) built from
  `GlassSurface`, `GlassSectionHeader`, `GlassStatusIndicator`, `GlassButton`,
  `GlassIconButton`, `GlassSlider`, `GlassProgressBar` and `GlassDivider`. The
  Plasmoid `main.qml` stays a hardware/CLI controller and keeps the existing
  debounced writes, request sequencing, unavailable states and event-driven
  PlasmaNM/BluezQt/MPRIS bindings. See [Control Center v2](#control-center-v2).
- **Launcher:** `GlassSectionHeader`, tokenized search field, row geometry and typography.
- **Ember Settings:** shared tokens, `GlassSectionHeader`, `GlassToggle`, theme-aware
  accent/background, and low-resource animation disabling.

## Component Gallery
The standalone gallery covers palette, typography, all three surface levels,
buttons/toggles/pills, sliders/progress/status, focus and disabled states, all four
theme variants, and balanced/low-resource modes. It does not require a live Plasma
session.

```bash
# Run in a normal desktop session
qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml theme/gallery/Gallery.qml

# Offscreen smoke check (quits after rendering)
QT_QPA_PLATFORM=offscreen qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml \
  -I theme/qml theme/gallery/Gallery.qml -- --smoke
```

The installer deploys the gallery to `~/.local/share/nabil-ember/gallery/`
alongside the shared module at `~/.local/share/nabil-ember/qml/NabilEmber/`.

## Control Center v2

`nabil.ember.controlcenter` separates reusable presentation from hardware state:

- **`theme/qml/NabilControlCenter/`** is a pure presentation module. It imports
  only Qt Quick and `NabilEmber`, owns no hardware interfaces or shell commands,
  and exposes state properties and action signals.
  - `ControlCenterPanel` — compact header, quick-settings grid, audio/brightness,
    media card, Appearance cards, Performance controls and battery/system footer.
  - `ControlCenterTile` — keyboard-accessible quick-settings tile with icon,
    label, state text, active/loading/unavailable feedback and accessible name.
  - `ControlCenterThemeCard` — compact theme swatch card with palette previews
    and an explicit selected indicator.
- **`theme/plasmoids/nabil.ember.controlcenter/contents/ui/main.qml`** remains
  the controller. It owns `Mpris2Model`, `PlasmaNM`, `BluezQt`,
  `Plasma5Support`, the `nabil-os` CLI, debounce timers and request tokens, and
  passes plain state into `ControlCenterPanel`. It subscribes to BluezQt init
  events and keeps existing 120 ms volume/brightness debounce, stale-reply
  protection and action guards.
- **No new polling or background work:** state refreshes on open or user action;
  MPRIS/network/Bluetooth update from native signals; work is visibility-gated
  by the popup's `expanded`/`visible` state.
- **Failure handling:** unavailable audio/brightness/Wi-Fi/Bluetooth show an
  explicit state and disable controls. Theme and performance changes are
  confirmed from `nabil-os ui-state`; failed, timed-out or malformed replies keep
  the previous state and show an error instead of optimistic UI. Gaming Mode
  displays that it owns performance until disabled.
- **Responsive layout:** quick tiles switch to one column below `300 px`
  (keeping full labels legible), theme cards switch to a 2×2 grid below
  `260 px`, and media transport moves below the track details below `300 px`.
  The panel is height-capped with an internal `Flickable`, focus-following
  scrolling and a subtle scroll affordance for very narrow or short popups.
- **Keyboard and accessibility:** tiles, sliders, transport buttons, theme
  cards and footer actions are focusable with visible focus rings and
  accessible names/roles. Disabled/unavailable controls are skipped.
- **Low-resource mode:** `EmberTokens.lowResource` disables nonessential motion
  and specular sheen across the panel.

### Isolated Preview

`theme/gallery/ControlCenterPreview.qml` renders `ControlCenterPanel` with
mock-only state and emits requests for theme, performance, scenario and
panel-width changes. It never imports Plasma, BluezQt, MPRIS or shell helpers
and never touches live hardware or session state. `Gallery.qml` embeds it; the
standalone `ControlCenterPreviewWindow.qml` adds CLI controls and offscreen
screenshot capture.

Scenarios: `normal`, `no-audio`, `no-brightness`, `no-media`, `loading`,
`failures`, `no-hardware`. Themes: `ember`, `nordic`, `minimal`, `ice`.
Performance: Balanced or Low Resource.

```bash
# Standalone preview with mock scenarios (options shown with defaults)
qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/ControlCenterPreviewWindow.qml -- \
  --scenario=normal --theme=ember --panel-width=392

# Offscreen smoke check
QT_QPA_PLATFORM=offscreen qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml \
  -I theme/qml theme/gallery/ControlCenterPreviewWindow.qml -- --smoke

# Offscreen screenshot of a scenario (all mock state; never launches Plasma)
QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=kde \
  qml6 -I /usr/lib/x86_64-linux-gnu/qt6/qml -I theme/qml \
  theme/gallery/ControlCenterPreviewWindow.qml -- \
  --scenario=failures --theme=nordic --no-controls \
  --screenshot=/tmp/control-center-preview.png
```

Other options: `--low-resource`, `--no-controls`, `--panel-width=<px>`
(minimum `240`), `--panel-height=<px>`, `--width=<px>`, `--height=<px>`.

The installer bundles `NabilControlCenter` into the Control Center Plasmoid and
deploys the gallery preview assets to
`~/.local/share/nabil-ember/gallery/`. `tests/installer.sh` verifies the
deployed/bundled module, preview assets and imports, and checks that the preview
and shared presentation files contain no live Plasma/BluezQt/MPRIS imports.
