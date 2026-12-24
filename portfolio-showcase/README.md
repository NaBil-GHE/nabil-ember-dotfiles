# Nabil Ember portfolio package

A self-contained case study for nabilll.tech, prepared from the local Nabil Ember Dotfiles checkout at `b4cf07c`. All paths in the JSON files resolve from this directory. The copy reflects the v2.3.0 changelog entry. The repository README’s release badge still reads v2.2.0.

## Integrate with a portfolio

1. Copy this directory into the site's static assets, for example under `/projects/nabil-ember/`. Keep the relative directory structure.
2. Read `project.json` at build time or fetch it as static JSON. Map its fields explicitly into the site's own project model. Use `shortDescription` on the index and `description` on the detail page. The Markdown case study provides the longer editorial version.
3. Resolve each asset against the package URL. Use `cover` on the card, `hero` above the case study and an absolute published URL for `socialPreview` in the page's Open Graph metadata. The three compositions use isolated preview screenshots.
4. Render each screenshot with its supplied alt text and caption. Show “Isolated preview” alongside each caption, including in a lightbox. Use the manifest's dimensions as intrinsic image sizes, constrain images with `max-width: 100%; height: auto`, and use a dark backing for transparent panels and the clock.
5. Embed `architecture.svg` with the alt text “Plasma widget controllers, shared QML presentation, native KDE providers and deployment tooling.” The architecture section in the case study supplies a text equivalent.

The screenshot entries use `path`, `title`, `alt`, `caption`, `captureType` and `method`. The manifest supplies pixel dimensions, exact byte lengths, SHA-256 digests and the source screenshots for each composition.

## Image provenance

Qt 6 rendered every interface locally at scale factor 1 using its offscreen platform and software scene graph. The capture processes used a temporary home and runtime directory with disconnected session and system buses. The cover artwork consists of typography, a dark background and real component captures. The only illustrated media art is the repository's gallery fixture. No personal wallpapers or live session images are included.

| Capture | Method |
| --- | --- |
| Control Center | The repository's ControlCenterPreviewWindow.qml in its normal scenario, preview controls hidden. The panel is 432 × 584. Four images use Balanced and one uses Ember / Low resource. |
| Launcher | LauncherPreviewWindow.qml in its normal and search scenarios, preview controls hidden. The 432 × 600 panel runs against the repository's sample apps and files. |
| Gallery | Gallery.qml at its default 1180 × 860 viewport. The image shows the top of its scrolling content. |
| Settings | The existing Settings.qml at 680 × 640, with an isolated CLI stub returning Ember, Balanced, three disabled flags and an empty wallpaper field. No buttons were invoked. |
| HUD, Clock and Media | Temporary Qt Quick Loaders instantiated the exact fullRepresentation subtree from each main.qml at its declared preferred size. Fixture inputs supplied unavailable sensors, a fixed clock and sample track metadata. These are presentation captures without the Plasma shell or live provider processes. |

The two repository preview windows supply their own grabToImage callback. Gallery and Settings were temporarily copied and instrumented with a capture timer and a parent painted in the original window color. Panel-only images have transparent exterior padding trimmed. Screenshot WebPs use lossless encoding with alpha where present. The hero uses both popup images at native size. The card and social compositions reduce their source panels proportionally.

**Capture limit.** A current full desktop overview would need a separately provisioned Plasma session with the deployed panel layout. This checkout supplies isolated component previews. The live desktop and archived desktop imagery were excluded. The four theme images show the same Control Center fixture across palettes. The two resource images show selected mode state; animation timing is documented in the case study.

## Audit trail

| Question | Evidence in the source repository |
| --- | --- |
| What shipped? | README.md, CHANGELOG.md and commits 82fc06b (design system), 2daf109 (Control Center), b4cf07c (Launcher). |
| What runs inside Plasma? | The five metadata.json and contents/ui/main.qml files under theme/plasmoids/. |
| What do the panels share? | theme/qml/NabilEmber/qmldir, EmberTokens.qml, theme/qml/NabilControlCenter/, theme/qml/NabilLauncher/ and docs/DESIGN_SYSTEM.md. |
| Where do state changes happen? | theme/bin/nabil-os, theme/settings/Settings.qml and the Launcher controller. |
| How is a setup recovered? | install.sh, uninstall.sh, scripts/deploy.py, theme/bin/sync-kwin-rules.sh and the CLI snapshot routines. Distribution-specific scope is documented in docs/DISTRO_SUPPORT.md. |
| What gets tested? | tests/launcher_search_test.js, tests/installer.sh and .github/workflows/validate.yml. Local results and measurement scope are in project-description.md. |

[Source at the audited revision](https://github.com/NaBil-GHE/nabil-ember-dotfiles/tree/b4cf07cb726cff890fbda87fa0d4217ffef41f7d) · [Project license](https://github.com/NaBil-GHE/nabil-ember-dotfiles/blob/b4cf07cb726cff890fbda87fa0d4217ffef41f7d/LICENSE)
