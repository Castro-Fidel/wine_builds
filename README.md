## Build WINE_LG for PortProton

Create chroot debian:

```# 01_create_debian_multi.sh```

Get source WINE_TKG and patchs it:

```$ ./02_get_wine < tkg | ge >```

Build from sources:

```$ 03_build_wine_debian_multi.sh```

## Build Proton LG in Steam Runtime

On an Ubuntu host with Docker available, run from this repository:

```bash
version=10-4
proton_dir="$PWD/../proton"
./01_create_debian_multi steamrt
./02_get_wine steamrt "$version" "$proton_dir"
./03_build_wine_debian_multi.sh steamrt "$proton_dir" "GE-Proton$version"
./04_ge_to_lg.sh "$version" "$proton_dir/build/GE-Proton$version.tar.gz"
```

Use a fresh Proton source directory. The source script clones the GE tag with
its submodules and applies the LG Wine patch. No Debian chroot is created.
For experimental ARM64 builds, pass `arm64` as the last argument to scripts
02 and 03 with an ARM-capable GE tag. Keep the `redist` archive and checksum
from `build/`; script 04 only packages x86/x64 components.

### Links to the sources
* https://github.com/Kron4ek/Wine-Builds
* https://dl.winehq.org/wine/source
* https://github.com/wine-staging/wine-staging
* https://github.com/Frogging-Family/wine-tkg-git
* https://github.com/Kron4ek/wine-tkg
* https://github.com/ValveSoftware/wine
* https://github.com/ValveSoftware/Proton
* https://github.com/GloriousEggroll/proton-ge-custom
* https://github.com/varmd/wine-wayland
* https://github.com/Kron4ek/wine-wayland
* https://gitlab.collabora.com/alf/wine/-/tree/wayland
* https://github.com/ClearlyClaire/wine
