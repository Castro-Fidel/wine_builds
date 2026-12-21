#!/usr/bin/env bash

########################################################################
## Build PROTON_LG from full GE-Proton source inside the Proton SDK
## (container image pinned by GE-Proton's configure.sh/Makefile).
########################################################################

set -Eeuo pipefail

if [[ "$(id -u)" == "0" ]] ; then
    echo "Do not run the script from the superuser!"
    exit 1
fi

missing=""
for PROGS in "git" "make" "docker" "tar" "xz" "bc" "strip" ; do
    if ! command -v "${PROGS}" &>/dev/null ; then
        missing+=" ${PROGS}"
    fi
done
if [[ -n "${missing}" ]] ; then
    echo "You will need to install:${missing}, and restart the script"
    exit 1
fi

export scriptdir="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
GE_SRC="${scriptdir}/proton-ge"

if [[ ! -f "${GE_SRC}/configure.sh" || ! -d "${GE_SRC}/wine" ]] ; then
    echo "GE-Proton source tree not found in ${GE_SRC}."
    echo "Run 02_get_wine ge <version> first."
    exit 1
fi

GE_VERSION="$(head -n 1 "${GE_SRC}/GE_VER" 2>/dev/null || true)"
if [[ -z "${GE_VERSION}" ]] ; then
    GE_VERSION="$(git -C "${GE_SRC}" describe --tags --exact-match 2>/dev/null \
        | sed 's/^GE-Proton//' || true)"
fi
if [[ -z "${GE_VERSION}" ]] ; then
    echo "Unable to determine GE-Proton version."
    exit 1
fi

PROTON_LG="PROTON_LG_${GE_VERSION//./-}"
export CCACHE_DIR="${CCACHE_DIR:-${HOME}/.ccache}"
mkdir -p "${CCACHE_DIR}"

BUILD_DIR="${PROTON_BUILD_DIR:-${scriptdir}/build-proton}"
mkdir -p "${BUILD_DIR}"

echo "GE_VERSION=${GE_VERSION}"
echo "PROTON_LG=${PROTON_LG}"
echo "GE_SRC=${GE_SRC}"
echo "BUILD_DIR=${BUILD_DIR}"
echo "CCACHE_DIR=${CCACHE_DIR}"

cd "${BUILD_DIR}" || exit 1

# configure.sh writes a Makefile pointing at the SDK image from the GE tree.
echo "Configuring Proton SDK build"
if ! "${GE_SRC}/configure.sh" \
        --build-name="${PROTON_LG}" \
        --container-engine=docker 2>&1 | tee "${BUILD_DIR}/configure.log" ; then
    echo "Proton SDK configuration failed!"
    exit 1
fi

# make redist creates its output directory with mv; remove artefacts from a
# previous local run so reruns do not nest the new directory inside the old one.
rm -rf "${BUILD_DIR}/${PROTON_LG}" "${BUILD_DIR}/redist"

echo "Building ${PROTON_LG} in Proton SDK"
if ! make redist 2>&1 | tee "${BUILD_DIR}/make.log" ; then
    echo "Proton SDK build failed!"
    exit 1
fi

REDIST_DIR="${BUILD_DIR}/${PROTON_LG}"
if [[ ! -d "${REDIST_DIR}/files" ]] ; then
    echo "Expected GE-Proton redist directory not found: ${REDIST_DIR}/files"
    exit 1
fi

echo "Repacking GE-Proton redist into ${PROTON_LG}"
PACKAGE_ROOT="${BUILD_DIR}/lg-package"
RESULT_DIR="${PACKAGE_ROOT}/${PROTON_LG}"
rm -rf "${PACKAGE_ROOT}"
mkdir -p "${RESULT_DIR}"

# Flatten Proton's files/ directory into the layout expected by PortProton.
cp -a "${REDIST_DIR}/files/." "${RESULT_DIR}/"
for file in LICENSE LICENSE.OFL PATENTS.AV1 ; do
    if [[ -f "${REDIST_DIR}/${file}" ]] ; then
        cp -a "${REDIST_DIR}/${file}" "${RESULT_DIR}/${file}"
    fi
done

# Remove development/runtime payload that is not part of PROTON_LG.
rm -f "${RESULT_DIR}/share/libtashkeel_model.ort"
rm -rf "${RESULT_DIR}/share/default_pfx" "${RESULT_DIR}/share/espeak-ng-data"
rm -rf "${RESULT_DIR}"/*w64-mingw32
rm -rf "${RESULT_DIR}/lib"/*w64-mingw32
rm -rf "${RESULT_DIR}/lib/pkgconfig" "${RESULT_DIR}/lib/cmake"
for dir in "${RESULT_DIR}"/lib/* ; do
    [[ -d "${dir}" ]] || continue
    rm -rf "${dir}/cmake" "${dir}/fst" "${dir}/glslang" \
        "${dir}/graphene-1.0" "${dir}/pkgconfig"
done
rm -f "${RESULT_DIR}"/lib/*/*steam*
rm -f "${RESULT_DIR}"/lib/wine/*/*steam*
rm -f "${RESULT_DIR}"/lib/wine/*/*-windows/winemenubuilder.exe

printf '%s\n' "${PROTON_LG}" > "${RESULT_DIR}/version"

echo "Stripping ELF files"
while IFS= read -r -d '' file ; do
    magic="$(head -c 4 "${file}" | od -An -tx1 | tr -d ' \n')"
    if [[ "${magic}" == "7f454c46" ]] ; then
        strip --strip-unneeded "${file}" 2>/dev/null || true
    fi
done < <(find "${RESULT_DIR}" -type f -print0)

chmod -R 755 "${RESULT_DIR}"

echo "Creating and compressing archive"
cd "${PACKAGE_ROOT}" || exit 1
tar -c -I 'xz --memlimit=8000MiB -9 -T0' \
    -f "${scriptdir}/${PROTON_LG}.tar.xz" "${PROTON_LG}"

sha256sum "${scriptdir}/${PROTON_LG}.tar.xz" \
    > "${scriptdir}/${PROTON_LG}.tar.xz.sha256sum"

echo "Done: ${scriptdir}/${PROTON_LG}.tar.xz"
