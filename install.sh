#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "Installing Nabil Ember KDE Plasma 6 setup..."
exec "$REPO_DIR/crimson-ember-2026-12-09/restore.sh"
