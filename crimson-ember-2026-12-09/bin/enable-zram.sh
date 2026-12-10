#!/usr/bin/env bash
set -euo pipefail

echo "Configuring low swappiness + ZRAM (zstd) for Nabil Ember..."

sudo tee /etc/sysctl.d/99-nabil-ember.conf >/dev/null << 'EOF'
vm.swappiness=10
vm.vfs_cache_pressure=50
EOF
sudo sysctl --system >/dev/null

sudo apt-get update -qq
sudo apt-get install -y systemd-zram-generator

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
