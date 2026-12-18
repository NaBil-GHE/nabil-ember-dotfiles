#!/usr/bin/env bash
# Keep the legacy entry point on the same backup-aware installation path.
set -euo pipefail
exec "$(dirname "${BASH_SOURCE[0]}")/../install.sh" "$@"
