#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-crimson}"

format_speed() {
  local bps=$1
  if [ "$bps" -ge 1048576 ]; then
    awk -v b="$bps" 'BEGIN {printf "%.1fM/s", b/1048576}'
  elif [ "$bps" -ge 1024 ]; then
    awk -v b="$bps" 'BEGIN {printf "%.0fK/s", b/1024}'
  else
    printf "%dB/s" "$bps"
  fi
}

case "$MODE" in
  ice)
    plasma-apply-colorscheme ObsidianIce >/dev/null 2>&1 || true
    plasma-apply-desktoptheme Sweet-mars >/dev/null 2>&1 || true
    kwriteconfig6 --file kdeglobals --group Icons --key Theme ObsidianIce-Icons
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile ObsidianIce.profile
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    echo "ice" > "$HOME/.cache/nabil-hud-mode"
    ;;
  crimson|neon)
    plasma-apply-colorscheme CrimsonEmber >/dev/null 2>&1 || true
    plasma-apply-desktoptheme Sweet-mars >/dev/null 2>&1 || true
    kwriteconfig6 --file kdeglobals --group Icons --key Theme CrimsonEmber-Icons
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile CrimsonEmber.profile
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    echo "crimson" > "$HOME/.cache/nabil-hud-mode"
    ;;
  nordic)
    plasma-apply-colorscheme NordicDarker >/dev/null 2>&1 || true
    plasma-apply-desktoptheme Nordic-darker >/dev/null 2>&1 || true
    kwriteconfig6 --file kdeglobals --group Icons --key Theme Nordic-darker
    qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
    echo "nordic" > "$HOME/.cache/nabil-hud-mode"
    ;;
  stats)
    # 1. CPU % (zero-sleep delta using /tmp cache)
    read -r _ u2 n2 s2 i2 io2 irq2 sirq2 _ < /proc/stat
    t2=$((u2+n2+s2+i2+io2+irq2+sirq2))
    cpu_cache="/tmp/nabil-hud-cpu-${USER}"
    cpu=0
    if [ -f "$cpu_cache" ]; then
      read -r t1 i1 < "$cpu_cache" || true
      dt=$((t2 - ${t1:-0}))
      di=$((i2 - ${i1:-0}))
      if [ "$dt" -gt 0 ]; then
        cpu=$(( (100 * (dt - di)) / dt ))
      fi
    fi
    echo "$t2 $i2" > "$cpu_cache"

    # 2. RAM %
    mem_total=$(awk '/MemTotal:/ {print $2}' /proc/meminfo)
    mem_avail=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
    mem_used=$((mem_total - mem_avail))
    ram=$(( (100 * mem_used) / mem_total ))
    ram_gb=$(awk -v u="$mem_used" -v t="$mem_total" 'BEGIN {printf "%.1f/%.1fG", u/1048576, t/1048576}')

    # 3. CPU Temperature (°C) - prefer x86_pkg_temp or TCPU
    temp_c=0
    for z in /sys/class/thermal/thermal_zone*; do
      t_type=$(cat "$z/type" 2>/dev/null || true)
      if [ "$t_type" = "x86_pkg_temp" ] || [ "$t_type" = "TCPU" ]; then
        raw=$(cat "$z/temp" 2>/dev/null || echo 0)
        temp_c=$((raw / 1000))
        break
      fi
    done

    # 4. Network speed (bytes/sec)
    iface=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}')
    rx_str="0B/s"
    tx_str="0B/s"
    if [ -n "${iface:-}" ]; then
      read -r rx_now tx_now < <(awk -v dev="${iface}:" '$1==dev {print $2, $10}' /proc/net/dev)
      now_ms=$(date +%s%3N)
      net_cache="/tmp/nabil-hud-net-${USER}"
      if [ -f "$net_cache" ]; then
        read -r prev_ms prev_rx prev_tx < "$net_cache" || true
        elapsed_ms=$((now_ms - ${prev_ms:-0}))
        if [ "$elapsed_ms" -gt 200 ] && [ "${rx_now:-0}" -ge "${prev_rx:-0}" ] && [ "${tx_now:-0}" -ge "${prev_tx:-0}" ]; then
          rx_bps=$(( ( (rx_now - prev_rx) * 1000 ) / elapsed_ms ))
          tx_bps=$(( ( (tx_now - prev_tx) * 1000 ) / elapsed_ms ))
          rx_str=$(format_speed "$rx_bps")
          tx_str=$(format_speed "$tx_bps")
        fi
      fi
      echo "$now_ms ${rx_now:-0} ${tx_now:-0}" > "$net_cache"
    else
      iface="offline"
    fi

    mode=$(cat "$HOME/.cache/nabil-hud-mode" 2>/dev/null || echo "crimson")
    echo "${cpu}|${ram}|${ram_gb}|${mode}|${temp_c}|${rx_str}|${tx_str}|${iface}"
    ;;
esac
