import QtQuick

// Level 2 popup/card surface. Keeps callers free of repeated glass defaults.
GlassSurface {
    level: 2
    radius: EmberTokens.radiusMd
    showSpecular: !EmberTokens.lowResource
}
