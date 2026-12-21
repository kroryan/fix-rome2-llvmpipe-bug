#!/usr/bin/env bash
set -euo pipefail
exec flatpak run com.valvesoftware.Steam -compat-force-slr off "$@"
