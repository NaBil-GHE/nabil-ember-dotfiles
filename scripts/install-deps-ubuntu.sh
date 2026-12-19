#!/usr/bin/env bash
# Ubuntu / Debian dependency installer for Nabil Ember (KDE Plasma 6)
set -euo pipefail

echo "[ubuntu] Installing optional runtime dependencies (fonts, tools, PipeWire CLI)..."
sudo apt-get update -qq
sudo apt-get install -y \
  fonts-hack \
  fonts-ubuntu \
  wireplumber \
  python3 \
  python3-pil qml-qt6 \
  qt6-tools-dev-tools || true

echo "[ubuntu] Optional dependencies check complete."
