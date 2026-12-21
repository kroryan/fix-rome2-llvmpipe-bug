#!/usr/bin/env bash
set -euo pipefail
APP_ID=com.valvesoftware.Steam
STATE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rome2-nvidia-fix"
BACKUP="$STATE_DIR/localconfig.vdf.backup"

flatpak override --user --unset-env=__NV_PRIME_RENDER_OFFLOAD \
  --unset-env=__GLX_VENDOR_LIBRARY_NAME \
  --unset-env=__VK_LAYER_NV_optimus \
  --unset-env=LD_LIBRARY_PATH \
  "$APP_ID"

if [[ -f "$BACKUP" ]]; then
  target=$(cat "$STATE_DIR/config_path" 2>/dev/null || true)
  if [[ -n "$target" ]]; then
    cp -a "$BACKUP" "$target"
    echo "Restored Steam config backup to $target"
  fi
fi
echo "Removed the Rome II NVIDIA Flatpak overrides. Restart Steam to apply."
