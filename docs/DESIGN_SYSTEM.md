# Nabil Ember — Ember Glass QML Design System

Shared, lightweight Qt Quick 6 design tokens and reusable components located in `theme/qml/NabilEmber/`.

## Design Principles
- **Zero `ShaderEffect` / `DropShadow`:** Glass depth is achieved with a single translucent fill, a thin `1px` neutral rim, and an optional lightweight vertical specular gradient (`GlassSurface`).
- **Visibility-gated transitions:** All `Behavior` animations are disabled when hidden (`visible == false`) or when `EmberTokens.lowResource` is enabled.
- Kirigami supplies the Plasma highlight color and reduced-motion setting.

## Core Tokens (`EmberTokens`)
- **Palette:** `charcoal` (`#0D0D11`), `deepRed` (`#8D080D`), `crimson` (`#FF3547`), `orangeGlow` (`#FF713D`)
- **Typography:** `fontUi` (`Ubuntu Sans`), `fontMono` (`JetBrains Mono`), sizes `textXs` (`10`) through `textXl` (`22`)
- **Spacing & Radii:** `spaceXs/Sm/Md/Lg` (`4/8/12/16`), `radiusSm/Md/Lg` (`8/12/18`)
- **Performance Toggle:** `EmberTokens.lowResource` (`animFast = 0`, `animNormal = 0`, specular layer hidden)

## Components
| Component | Purpose |
| --- | --- |
| `EmberTokens` | Singleton design tokens (colors, spacing, radii, typography, animation timings) |
| `GlassSurface` | Translucent card with neutral rim + single lightweight specular sheen |
| `GlassPill` | Compact panel pill with hover/active border transition |
| `GlassButton` | Interactive button with pressed/hover/active/disabled states, keyboard activation (Enter/Space) and a visible 2px focus ring |
| `EmberCompactButton` | Lightweight compact button for pill/toolbar controls with Tab focus, Enter/Return/Space activation, disabled state and a visible 2px focus ring |
| `GlassProgressBar` | Horizontal progress bar with Deep Red → Crimson/Orange fill |
| `GlassDivider` | Subtle `1px` ember separator |
