#!/usr/bin/env bash
# Compatibility wrapper delegating theme switches to nabil-os
set -euo pipefail
exec "$HOME/.local/bin/nabil-os" theme "${1:-ember}"
