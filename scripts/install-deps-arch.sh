#!/usr/bin/env bash
# Arch Linux / derivatives dependency installer for Nabil Ember (KDE Plasma 6)
set -euo pipefail

echo "[arch] Installing optional runtime dependencies (fonts, tools, PipeWire CLI)..."
sudo pacman -S --needed --noconfirm \
  ttf-hack \
  ttf-ubuntu-font-family \
  wireplumber \
  python \
  python-pillow qt6-declarative \
  qt6-tools \
  breeze-icons

echo "[arch] Optional dependencies check complete."
