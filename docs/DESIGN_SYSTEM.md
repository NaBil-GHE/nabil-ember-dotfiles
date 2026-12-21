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
- **Control Center:** `GlassSectionHeader`, `GlassStatusIndicator`, `GlassToggle`
  for Wi-Fi/Bluetooth, `GlassSlider` for audio/brightness, `GlassIconButton` transport,
  accessible battery progress.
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
