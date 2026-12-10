#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-neon}"

case "$MODE" in
  neon)
    plasma-apply-colorscheme Sweet >/dev/null 2>&1 || true
    plasma-apply-desktoptheme Sweet-mars >/dev/null 2>&1 || true
    kwriteconfig6 --file kdeglobals --group Icons --key Theme candy-icons
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile SweetNeon.profile
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    echo "neon" > "$HOME/.cache/nabil-hud-mode"
    ;;
  nordic)
    plasma-apply-colorscheme NordicDarker >/dev/null 2>&1 || true
    plasma-apply-desktoptheme Nordic-darker >/dev/null 2>&1 || true
    kwriteconfig6 --file kdeglobals --group Icons --key Theme Nordic-darker
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    echo "nordic" > "$HOME/.cache/nabil-hud-mode"
    ;;
  stats)
    # Fast single-shot CPU & RAM percentage reader
    read -r _ u1 n1 s1 i1 io1 irq1 sirq1 _ < /proc/stat
    sleep 0.2
    read -r _ u2 n2 s2 i2 io2 irq2 sirq2 _ < /proc/stat
    t1=$((u1+n1+s1+i1+io1+irq1+sirq1))
    t2=$((u2+n2+s2+i2+io2+irq2+sirq2))
    dt=$((t2-t1))
    di=$((i2-i1))
    cpu=0
    if [ "$dt" -gt 0 ]; then
      cpu=$(( (100 * (dt - di)) / dt ))
    fi
    mem_total=$(awk '/MemTotal:/ {print $2}' /proc/meminfo)
    mem_avail=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
    mem_used=$((mem_total - mem_avail))
    ram=$(( (100 * mem_used) / mem_total ))
    ram_gb=$(awk -v u="$mem_used" -v t="$mem_total" 'BEGIN {printf "%.1f/%.1fG", u/1048576, t/1048576}')
    mode=$(cat "$HOME/.cache/nabil-hud-mode" 2>/dev/null || echo "neon")
    echo "${cpu}|${ram}|${ram_gb}|${mode}"
    ;;
esac
