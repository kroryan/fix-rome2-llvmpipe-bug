#!/usr/bin/env bash
set -euo pipefail

APP_ID=com.valvesoftware.Steam
GAME_ID=214950
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/rome2-nvidia-fix"
STATE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rome2-nvidia-fix"

command -v flatpak >/dev/null || { echo "flatpak is required" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is required" >&2; exit 1; }

NVIDIA_EXT=$(flatpak --gl-drivers | awk '/^nvidia-/ {print; exit}')
[[ -n "$NVIDIA_EXT" ]] || { echo "No Flatpak NVIDIA graphics extension was detected" >&2; exit 1; }
NVIDIA_VERSION=${NVIDIA_EXT#nvidia-}
I386_LIB="/usr/lib/i386-linux-gnu/GL/${NVIDIA_EXT}/lib"
X86_64_LIB="/usr/lib/x86_64-linux-gnu/GL/${NVIDIA_EXT}/lib"

flatpak run --command=sh "$APP_ID" -c "test -e '$I386_LIB/libGLX_nvidia.so.0' && test -e '$X86_64_LIB/libGLX_nvidia.so.0'" || {
  echo "NVIDIA GL libraries for $NVIDIA_EXT are not available inside the Steam Flatpak" >&2
  exit 1
}

flatpak override --user \
  --env=__NV_PRIME_RENDER_OFFLOAD=1 \
  --env=__GLX_VENDOR_LIBRARY_NAME=nvidia \
  --env=__VK_LAYER_NV_optimus=NVIDIA_only \
  --env="LD_LIBRARY_PATH=$I386_LIB:$X86_64_LIB" \
  "$APP_ID"
mkdir -p "$INSTALL_DIR" "$STATE_DIR"
cp "$(dirname "$0")/launch-steam.sh" "$INSTALL_DIR/launch-steam.sh"
cp "$(dirname "$0")/uninstall.sh" "$INSTALL_DIR/uninstall.sh"
chmod +x "$INSTALL_DIR/launch-steam.sh" "$INSTALL_DIR/uninstall.sh"

python3 - "$GAME_ID" "$STATE_DIR" <<'PY'
from pathlib import Path
import os, shutil, sys

appid, state_dir = sys.argv[1], Path(sys.argv[2])
steam = Path.home()/'.var/app/com.valvesoftware.Steam/.local/share/Steam'
configs = list(steam.glob('userdata/*/config/localconfig.vdf'))
if not configs:
    raise SystemExit('Could not find Steam user config files')
config = max(configs, key=lambda p:p.stat().st_mtime)
backup = state_dir/'localconfig.vdf.backup'
if not backup.exists():
    backup.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(config, backup)
state_dir.mkdir(parents=True, exist_ok=True)
(state_dir/'config_path').write_text(str(config))
lines = config.read_text().splitlines()
start = next((i for i,line in enumerate(lines) if line.strip()==f'"{appid}"'), None)
if start is None:
    raise SystemExit(f'AppID {appid} is not present in {config}')
depth=0; entered=False
for i in range(start+1, len(lines)):
    depth += lines[i].count('{')-lines[i].count('}')
    entered |= depth>0
    if entered and '"LaunchOptions"' in lines[i]:
        lines[i]='\t\t\t\t\t\t"LaunchOptions"\t\t"PROTON_USE_WINED3D=1 %command%"'
        break
    if entered and depth==0:
        raise SystemExit(f'AppID {appid} has no LaunchOptions field')
else:
    raise SystemExit(f'AppID {appid} has no LaunchOptions field')
config.write_text('\n'.join(lines)+'\n')
print(f'Set Rome II launch options in {config}')
PY

echo "Applied NVIDIA Flatpak GL workaround for $NVIDIA_EXT (version $NVIDIA_VERSION)."
echo "Fully exit Steam, then run: $INSTALL_DIR/launch-steam.sh"
