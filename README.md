## Build WINE_LG for PortProton

Create chroot debian:

```# 01_create_debian_multi.sh```

Get source WINE_TKG and patchs it:

```$ ./02_get_wine < tkg | ge >```

Build from sources:

```$ 03_build_wine_debian_multi.sh```

For GE-Proton (`PROTON_LG`), build in the Proton SDK container instead of the Debian chroot (requires Docker):

```$ ./02_get_wine ge 10-4```

```$ ./03_build_proton_sdk.sh```

`03_build_proton_sdk.sh` uses the full GE-Proton tree and its pinned SDK image via `configure.sh` / `make redist`, then repacks the result into `PROTON_LG_*.tar.xz` without using `extra/`.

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
