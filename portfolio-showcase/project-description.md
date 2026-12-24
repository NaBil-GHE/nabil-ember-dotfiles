# Nabil Ember Dotfiles

A personal KDE Plasma 6 desktop, built in QML

## Project card

A personal KDE Plasma 6 setup with five custom widgets, a keyboard-first launcher and reversible deployment. Shared QML components carry the same visual language from a compact media pill to a full settings window.

## Full description

Nabil Ember grew out of a practical problem with keeping a customized Linux desktop: the details that make it comfortable are scattered across Plasma, KWin, GTK and individual applications. I collected those settings in one repository, then built the controls I wanted to use every day. A keyboard-first launcher searches installed applications and available KDE providers. A compact Control Center brings playback, device controls and session modes together. Both use the same QML components as the smaller desktop widgets. Behind the interface, a Bash CLI applies changes and a Python deployment tool records the files it replaces. That separation lets me exercise the panels with sample data, switch appearance without restarting the session, and recover the previous configuration after an installation.

## Project overview

The desktop combines a reproducible configuration with five QML widgets. The top panel and dock use compact 48 px layouts. A standalone gallery makes it possible to review the visual system and both popup panels independently of a running Plasma shell.

## Motivation

Moving a panel layout to another account can bring along absolute paths, unavailable widgets and assumptions about the original machine. Updating the layout can also overwrite someone’s existing rules. The engineering goal was to make a personal desktop reproducible while giving each managed change a recovery path.

## Technical architecture

**Plasma integration.** Plasma 6 hosts five Plasmoid packages. Their controllers bind QML to KDE services. Ember Settings is a separate Qt Quick application that requests state and changes through nabil-os.

**Shared presentation.** NabilEmber exports EmberTokens and twelve controls. NabilControlCenter and NabilLauncher compose them into panels. The installer bundles the required modules inside each widget. The gallery instantiates the panel views with sample models.

**Commands and state.** nabil-os coordinates appearance, effects and session commands. Theme and performance choices persist in the XDG state directory. The Launcher separately keeps sanitized pins and optional usage history in nabil-ember-launcherrc.

**Deployment.** Bash orchestrates installation. scripts/deploy.py rewrites home paths, encodes file URLs and keeps a per-path rollback manifest. Separate dependency helpers cover Ubuntu and Arch families. Repository documentation records live validation on Ubuntu with Plasma 6.6.7 Wayland and syntax verification for the Arch path.

[View the architecture diagram](architecture.svg)

## Key features

**Liquid Glass v2.** Four palettes share semantic type, spacing, focus, status and motion tokens. Buttons, sliders and toggles carry accessible names and roles. Focus rings and keyboard activation extend into the Media controls.

**Control Center v2.** Wi-Fi and Bluetooth tiles sit beside Focus and Gaming controls. Audio and brightness sliders distinguish missing hardware from failed commands. The media card follows the current MPRIS player and checks transport capabilities.

**Smart Launcher v2.** Kicker supplies installed apps. KRunner supplies file and System Settings results when their providers are available. Search folds accents, ranks partial matches and deduplicates results. Arrow keys navigate, Enter activates and Ctrl+P toggles a pin. Ember actions use a fixed allowlist.

**Glanceable widgets.** The HUD subscribes to KSysGuard CPU, memory, temperature and network sensors. The clock schedules its next update around the minute boundary. The Media pill reacts to MPRIS2 changes. Notification inhibition quiets these views.

**Appearance and session.** Ember, Nordic, Minimal and Obsidian Ice switch KDE schemes, desktop styles, icons and GTK styling. Optional wallpaper-derived accents follow wallpapers selected through Ember. Settings exposes appearance, Focus, Gaming and resource controls.

**Performance profiles.** Balanced enables blur and uses a 0.75 animation factor. Low Resource disables blur and sets the factor to zero. Gaming saves the previous performance choice and restores it when disabled.

**Deployment and recovery.** Installation retains original managed paths across reinstalls. Uninstall restores originals and removes newly deployed paths. Named CLI snapshots separately overlay saved files, preserve unrelated files and take a safety snapshot before restore. VS Code and system settings are outside CLI snapshots.

## Technical challenges

**Keeping UI state honest.** The Control Center debounces slider writes, tags requests and checks returned state before accepting a theme or performance change. A stale reply cannot overwrite a newer interaction.

**Searching without another index.** The Launcher caches Kicker apps and queries KDE runners only while open, after a 120 ms debounce. It caps local storage at 32 pins and 60 history entries. Users can disable recording or clear history.

**Moving between accounts.** The deployer rewrites paths for the destination account, including spaces and non-ASCII characters in file URLs. KWin rules merge by stable project identifiers so unrelated rules survive reinstall.

## Technology stack

KDE Plasma 6, Qt Quick / QML, Kirigami, JavaScript, Bash, Python 3, KWin, Kicker / KRunner, KSysGuard, MPRIS2, GitHub Actions.

## Performance measurements

Time inside rankItems only. One local run with Node v24.21.0, 30 calls per dataset, four rotating synthetic queries and a result limit of 60. This excludes provider, disk, rendering and input latency.

| Synthetic apps | Mean | p95 |
| ---: | ---: | ---: |
| 100 | 0.741 ms | 1.384 ms |
| 500 | 1.466 ms | 2.093 ms |
| 1,000 | 2.710 ms | 3.486 ms |

HUD sensor rate limits are 2,500 ms in Balanced and 5,000 ms in Low Resource for the main readouts. Shared fast, normal and slow motion tokens change from 120, 180 and 240 ms to zero. These are configured intervals. Desktop-wide CPU, memory, battery and frame time were not measured.

## Testing and reliability

On pushes and pull requests to main, GitHub Actions checks Bash syntax, theme JSON and installer help, runs the Node launcher suite, and exercises isolated installation, failure recovery, snapshots and rollback. For this showcase, local checks passed for Bash syntax, all seven theme JSON files and the Node suite. The offscreen Launcher keyboard smoke sequence finished with one result at index zero. The installation suite was inspected only. A live accessibility or hardware audit was outside this capture.

## Development status

Implemented through the v2.3.0 changelog entry, including Smart Launcher v2. Liquid Glass v2 and Control Center v2 landed in v2.2.0. The existing Settings UI is included. The proposed Ember Settings redesign remains roadmap work.

[GitHub repository](https://github.com/NaBil-GHE/nabil-ember-dotfiles) · [Audited revision](https://github.com/NaBil-GHE/nabil-ember-dotfiles/tree/b4cf07cb726cff890fbda87fa0d4217ffef41f7d)
