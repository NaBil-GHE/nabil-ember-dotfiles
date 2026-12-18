#!/usr/bin/env bash
# Cross-distro (Ubuntu/Debian & Arch Linux) zstd ZRAM + low swappiness setup
set -euo pipefail

detect_distro() {
  if [ -r /etc/os-release ]; then
    # shellcheck source=/dev/null
    source /etc/os-release
    case "${ID:-} ${ID_LIKE:-}" in
      *arch*) echo "arch" ;;
      *ubuntu*|*debian*) echo "ubuntu" ;;
      *) echo "unknown" ;;
    esac
  else
    echo "unknown"
  fi
}

helper="$(dirname "${BASH_SOURCE[0]}")/../../scripts/zram-config.sh"
if [[ ! -f "$helper" ]]; then helper="$HOME/.local/share/nabil-ember/zram-config.sh"; fi
[[ -f "$helper" ]] || exit 1
DISTRO=$(detect_distro)
echo "Configuring low swappiness + ZRAM (zstd) on distro: $DISTRO"

case "$DISTRO" in
  ubuntu)
    sudo apt-get update -qq
    sudo apt-get install -y systemd-zram-generator
    ;;
  arch)
    sudo pacman -S --needed --noconfirm zram-generator
    ;;
  *)
    echo "Unsupported distro for automatic zram-generator install. Install systemd-zram-generator / zram-generator manually." >&2
    exit 1
    ;;
esac

bash "$helper" apply
echo ""
echo "✔ ZRAM + low swappiness active!"
swapon --show
echo "vm.swappiness = $(cat /proc/sys/vm/swappiness)"
