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

DISTRO=$(detect_distro)
echo "Configuring low swappiness + ZRAM (zstd) on distro: $DISTRO"

sudo tee /etc/sysctl.d/99-nabil-ember.conf >/dev/null << 'EOF'
vm.swappiness=10
vm.vfs_cache_pressure=50
EOF
sudo sysctl --system >/dev/null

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

sudo tee /etc/systemd/zram-generator.conf >/dev/null << 'EOF'
[zram0]
zram-size = ram / 2
compression-algorithm = zstd
swap-priority = 100
EOF

sudo systemctl daemon-reload
sudo systemctl start systemd-zram-setup@zram0.service

echo ""
echo "✔ ZRAM + low swappiness active!"
swapon --show
echo "vm.swappiness = $(cat /proc/sys/vm/swappiness)"
