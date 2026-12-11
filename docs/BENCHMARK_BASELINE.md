# Phase 2 — Performance Baseline (`Nabil Ember`)

- **Timestamp:** `2026-12-11T20:40:14+01:00`
- **Branch / Commit:** `perf/liquid-glass-optimization` (`3a51a4f`)
- **Hardware:** Intel Core i5-1135G7 (8 threads), `7107 MiB` usable RAM (`8 GB` class), Intel Xe iGPU (`/sys/class/drm/card1`)
- **OS / Desktop:** Ubuntu 26.04.1 LTS, Kernel `7.0.0-44-generic`, KDE Plasma `6.6.7`, KWin `6.6.7` (Wayland)
- **Script:** `scripts/benchmark.sh`

---

## Baseline Measurements

| Metric | Baseline Value | Notes |
| --- | --- | --- |
| **System RAM Used (est)** | `4165 MiB` / `7107 MiB` | Includes active user session |
| **System RAM Available** | `2942 MiB` | — |
| **Swap Used** | `750 / 7649 MiB` | ZRAM `zstd` `3.5G`: `667.9M → 154.4M` (`~4.3×` ratio) |
| **System Idle CPU (5s avg)** | `4.37%` | `/proc/stat` delta over 5s |
| **`plasmashell` RSS** | `466.1 MiB` | PID `87792` |
| **`plasmashell` CPU (5s)** | `2.60%` (1-core %) | `/proc/<pid>/stat` jiffies delta |
| **`kwin_wayland` RSS** | `172.4 MiB` | PID `3229` |
| **`kwin_wayland` CPU (5s)** | `5.80%` (1-core %) | `/proc/<pid>/stat` jiffies delta |
| **Intel iGPU Freq** | `300 MHz` → `817 MHz` | `/sys/class/drm/card1/gt_cur_freq_mhz` |
| **`sweet-mode-switch.sh stats`** | `61 ms` avg (3 runs) | Forked every `5s` by `nabil.sweetneon.hud` |
| **`crimson-media.sh status`** | `113 ms` avg (3 runs) | Forked every `5s` by `nabil.crimson.media` |
| **KRunner DBus Ping** | `820 ms` | Cold `qdbus6 org.kde.krunner /App query ""` |
| **Plasma Startup Time** | `1504 ms` | `systemctl --user restart` → DBus `org.kde.plasmashell` ready |

### Isolated Per-Widget Overhead (`plasmawindowed`, 5s sample)

| Widget | Isolated `plasmawindowed` RSS | 5s Host CPU | Caveat |
| --- | --- | --- | --- |
| `nabil.sweetneon.hud` | `147.0 MiB` | `0.00%` | RSS includes shared Qt6/Plasma host (~145 MiB); child shell CPU (`61 ms`/poll) is billed to forked subprocesses, not host PID |
| `nabil.sweetneon.clock` | `152.7 MiB` | `0.00%` | Pure QML `Timer` (`15s`), no subprocesses |
| `nabil.crimson.media` | `153.0 MiB` | `0.00%` | Child `qdbus6` CPU (`113 ms`/poll) is billed to forked subprocesses, not host PID |

---

## Key Optimization Targets Identified by Baseline
1. **Eliminate `113 ms` / 5s `crimson-media.sh` polling** → replace with event-driven `org.kde.plasma.private.mpris` (`0` shell forks).
2. **Eliminate `61 ms` / 5s `sweet-mode-switch.sh` polling** → replace with native `org.kde.ksysguard.sensors` and pause updates when hidden.
3. **Reduce `kwin_wayland` (`5.80%` CPU) & Lock Screen redraws** → remove continuous 1s colon animation and `DropShadow` offscreen pass in `LockScreenUi.qml`, stop splash animations on completion.
4. **Re-run `./scripts/benchmark.sh`** after Phases 3, 5, 8, and 10 to record verified before/after deltas.
