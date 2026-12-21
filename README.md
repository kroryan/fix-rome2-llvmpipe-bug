# Fix Rome II using llvmpipe with Flatpak Steam

This workaround was verified on Pop!_OS with Flatpak Steam, GE-Proton 11, and an NVIDIA RTX 4060 Laptop GPU.

Rome II is a 32-bit Windows game. In this setup, Steam's runtime selected Mesa's software renderer (`llvmpipe`) even though the NVIDIA 32-bit Flatpak graphics extension was installed. The fix adds the matching NVIDIA GL library directories to Flatpak Steam's environment and runs Steam with `-compat-force-slr off`. Rome II then uses Wined3D and loads `libGLX_nvidia` instead of llvmpipe.

## Install

From a terminal:

```bash
curl -fsSL https://github.com/kroryan/fix-rome2-llvmpipe-bug/archive/refs/heads/main.tar.gz | tar -xz
cd fix-rome2-llvmpipe-bug-main
./install.sh
```

The installer:

- Detects the installed Flatpak NVIDIA graphics extension version.
- Adds the 32-bit and 64-bit NVIDIA GL library paths and NVIDIA selection variables to the Steam Flatpak override.
- Sets Rome II's Steam launch option to `PROTON_USE_WINED3D=1 %command%`.
- Saves a backup of the Steam per-user configuration before editing it.

After installation, fully exit Steam and start it with the included wrapper:

```bash
~/.local/share/rome2-nvidia-fix/launch-steam.sh
```

Then launch Rome II from Steam. The wrapper passes `-compat-force-slr off` to Steam.

## Manual setup

If you do not want the installer to edit Steam's local configuration, set these Flatpak overrides manually, replacing the NVIDIA version with the one returned by `flatpak --gl-drivers`:

```bash
flatpak override --user \
  --env=__NV_PRIME_RENDER_OFFLOAD=1 \
  --env=__GLX_VENDOR_LIBRARY_NAME=nvidia \
  --env=__VK_LAYER_NV_optimus=NVIDIA_only \
  --env=LD_LIBRARY_PATH=/usr/lib/i386-linux-gnu/GL/nvidia-595-104-02/lib:/usr/lib/x86_64-linux-gnu/GL/nvidia-595-104-02/lib \
  com.valvesoftware.Steam
```

Set Rome II's Steam launch option to:

```text
PROTON_USE_WINED3D=1 %command%
```

## Uninstall

```bash
~/.local/share/rome2-nvidia-fix/uninstall.sh
```

The uninstaller removes the overrides this project adds and restores the backed-up Steam config when available.

## Verify

While Rome II is running, its process should map NVIDIA GL libraries:

```bash
grep -E 'libGLX_nvidia|libnvidia-glcore' /proc/$(pgrep -f 'rome2.exe' | head -n1)/maps
```

The process should not map `llvmpipe` as its renderer. NVIDIA's `nvidia-smi` should also show GPU activity while the game is rendering.

## Notes

- Steam must be fully restarted after installing the Flatpak overrides.
- The game launch option is set for the most recently modified Steam user config under `userdata/`.
- This workaround is specific to Flatpak Steam and the matching NVIDIA Flatpak GL extensions.
