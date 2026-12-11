#!/usr/bin/env bash
# Reproducible Performance Benchmark for Nabil Ember (KDE Plasma 6)
# Usage: ./scripts/benchmark.sh [--skip-restart] [--skip-widgets]
set -euo pipefail

SKIP_RESTART=false
SKIP_WIDGETS=false
for arg in "$@"; do
  case "$arg" in
    --skip-restart) SKIP_RESTART=true ;;
    --skip-widgets) SKIP_WIDGETS=true ;;
  esac
done

CLK_TCK=$(getconf CLK_TCK)

read_cpu_totals() {
  awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8, $5}' /proc/stat
}

read_proc_jiffies() {
  local pid=$1
  if [ -r "/proc/$pid/stat" ]; then
    awk '{print $14+$15}' "/proc/$pid/stat" 2>/dev/null || echo 0
  else
    echo 0
  fi
}

read_proc_rss_mb() {
  local pid=$1
  if [ -r "/proc/$pid/status" ]; then
    awk '/^VmRSS:/ {printf "%.1f", $2/1024}' "/proc/$pid/status" 2>/dev/null || echo "0.0"
  else
    echo "0.0"
  fi
}

echo "============================================================"
echo " Nabil Ember — Reproducible Performance Benchmark"
echo " Timestamp : $(date -Iseconds)"
echo " Host      : $(hostname) | Kernel $(uname -r)"
echo " Plasma    : $(plasmashell --version 2>/dev/null || echo unknown)"
echo "============================================================"

# 1. Memory, Swap & ZRAM
echo ""
echo "[1] Memory & Swap"
awk '
  /^MemTotal:/     { tot=$2/1024 }
  /^MemAvailable:/ { avail=$2/1024 }
  /^SwapTotal:/    { stot=$2/1024 }
  /^SwapFree:/     { sfree=$2/1024 }
  END {
    printf "  RAM Total      : %.0f MiB\n", tot
    printf "  RAM Used (est) : %.0f MiB\n", tot - avail
    printf "  RAM Available  : %.0f MiB\n", avail
    printf "  Swap Used      : %.0f / %.0f MiB\n", stot - sfree, stot
  }
' /proc/meminfo
if command -v zramctl >/dev/null 2>&1; then
  zramctl --noheadings --output NAME,ALGORITHM,DISKSIZE,DATA,COMPR,TOTAL 2>/dev/null | sed 's/^/  ZRAM           : /' || true
fi

# 2. 5-Second Idle CPU, plasmashell, kwin_wayland & iGPU frequency
echo ""
echo "[2] 5-Second Sample (System CPU, plasmashell, kwin_wayland, iGPU)"
PS_PID=$(pgrep -xo plasmashell || true)
KW_PID=$(pgrep -xo kwin_wayland || true)

read -r cpu_t1 cpu_i1 < <(read_cpu_totals)
ps_j1=$([ -n "$PS_PID" ] && read_proc_jiffies "$PS_PID" || echo 0)
kw_j1=$([ -n "$KW_PID" ] && read_proc_jiffies "$KW_PID" || echo 0)
gpu_f1=$(cat /sys/class/drm/card1/gt_cur_freq_mhz 2>/dev/null || echo "N/A")

sleep 5

read -r cpu_t2 cpu_i2 < <(read_cpu_totals)
ps_j2=$([ -n "$PS_PID" ] && read_proc_jiffies "$PS_PID" || echo 0)
kw_j2=$([ -n "$KW_PID" ] && read_proc_jiffies "$KW_PID" || echo 0)
gpu_f2=$(cat /sys/class/drm/card1/gt_cur_freq_mhz 2>/dev/null || echo "N/A")

awk -v t1="$cpu_t1" -v t2="$cpu_t2" -v i1="$cpu_i1" -v i2="$cpu_i2" \
    -v pj1="$ps_j1" -v pj2="$ps_j2" -v kj1="$kw_j1" -v kj2="$kw_j2" \
    -v hz="$CLK_TCK" '
  BEGIN {
    dt = t2 - t1; di = i2 - i1;
    sys_cpu = (dt > 0) ? (100.0 * (dt - di) / dt) : 0;
    ps_cpu  = (pj2 - pj1) * 100.0 / (5.0 * hz);
    kw_cpu  = (kj2 - kj1) * 100.0 / (5.0 * hz);
    printf "  System CPU (5s avg)   : %.2f%%\n", sys_cpu
    printf "  plasmashell CPU (5s)  : %.2f%% (1-core %%)\n", ps_cpu
    printf "  kwin_wayland CPU (5s) : %.2f%% (1-core %%)\n", kw_cpu
  }
'
echo "  plasmashell RSS       : $([ -n "$PS_PID" ] && read_proc_rss_mb "$PS_PID" || echo N/A) MiB (PID ${PS_PID:-none})"
echo "  kwin_wayland RSS      : $([ -n "$KW_PID" ] && read_proc_rss_mb "$KW_PID" || echo N/A) MiB (PID ${KW_PID:-none})"
echo "  Intel iGPU Freq       : start=${gpu_f1} MHz, end=${gpu_f2} MHz"

# 3. Helper script execution latency
echo ""
echo "[3] Widget Helper Script Latency (3-run avg)"
for entry in \
  "sweet-mode-switch.sh stats:$HOME/.local/bin/sweet-mode-switch.sh stats" \
  "crimson-media.sh status:$HOME/.local/bin/crimson-media.sh status"; do
  label="${entry%%:*}"
  cmd="${entry#*:}"
  bin="${cmd%% *}"
  if [ -x "$bin" ]; then
    total_ms=0
    for _ in 1 2 3; do
      t0=$(date +%s%3N)
      $cmd >/dev/null 2>&1 || true
      t1=$(date +%s%3N)
      total_ms=$((total_ms + t1 - t0))
    done
    printf "  %-28s : %d ms avg\n" "$label" $((total_ms / 3))
  fi
done

# 4. Isolated per-widget RSS & 5s CPU via plasmawindowed
if [ "$SKIP_WIDGETS" = false ] && command -v plasmawindowed >/dev/null 2>&1; then
  echo ""
  echo "[4] Isolated Per-Widget Overhead (plasmawindowed, 5s sample)"
  for wid in nabil.sweetneon.hud nabil.sweetneon.clock nabil.crimson.media; do
    if [ -d "$HOME/.local/share/plasma/plasmoids/$wid" ]; then
      plasmawindowed "$wid" >/dev/null 2>&1 &
      wpid=$!
      sleep 2
      if kill -0 "$wpid" 2>/dev/null; then
        wj1=$(read_proc_jiffies "$wpid")
        sleep 5
        wj2=$(read_proc_jiffies "$wpid")
        wrss=$(read_proc_rss_mb "$wpid")
        wcpu=$(awk -v j1="$wj1" -v j2="$wj2" -v hz="$CLK_TCK" 'BEGIN {printf "%.2f", (j2-j1)*100.0/(5.0*hz)}')
        kill "$wpid" 2>/dev/null || true
        wait "$wpid" 2>/dev/null || true
        printf "  %-24s : RSS=%6s MiB | 5s CPU=%5s%%\n" "$wid" "$wrss" "$wcpu"
      else
        printf "  %-24s : FAILED TO START\n" "$wid"
      fi
    fi
  done
fi

# 5. KRunner / Launcher DBus responsiveness
echo ""
echo "[5] KRunner DBus Latency"
t0=$(date +%s%3N)
qdbus6 org.kde.krunner /App org.kde.krunner.App.query "" >/dev/null 2>&1 || true
t1=$(date +%s%3N)
echo "  KRunner DBus ping     : $((t1 - t0)) ms"

# 6. Plasma Startup Time (systemd restart -> DBus ready)
if [ "$SKIP_RESTART" = false ]; then
  echo ""
  echo "[6] Plasma Startup Time (systemd restart -> DBus ready)"
  t0=$(date +%s%3N)
  systemctl --user restart plasma-plasmashell.service
  for _ in $(seq 1 100); do
    if qdbus6 org.kde.plasmashell /PlasmaShell >/dev/null 2>&1; then
      break
    fi
    sleep 0.1
  done
  t1=$(date +%s%3N)
  echo "  plasmashell ready in  : $((t1 - t0)) ms"
fi
echo "============================================================"
