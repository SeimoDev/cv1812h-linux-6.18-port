#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_ROOT="${WORKSPACE_ROOT:-$(cd "$ROOT/../.." && pwd)}"

LINUX_SOURCE_WINDOWS_DIR="${LINUX_SOURCE_WINDOWS_DIR:-$WORKSPACE_ROOT/work/linux-6.18}"
KERNEL_TAG="${KERNEL_TAG:-v6.18}"
WSL_WORKDIR="${WSL_WORKDIR:-$HOME/cv1812h-mainline-test}"
WSL_SOURCE_DIR="${WSL_SOURCE_DIR:-$WSL_WORKDIR/linux-6.18-src}"
WSL_BUILD_DIR="${WSL_BUILD_DIR:-$WSL_WORKDIR/out-linux-6.18-huashan}"
ARTIFACT_DIR="${ARTIFACT_DIR:-$WORKSPACE_ROOT/artifacts/linux-6.18-huashan}"
CROSS_COMPILE_DIR="${CROSS_COMPILE_DIR:-$WORKSPACE_ROOT/work/third_party/host-tools/gcc/riscv64-linux-x86_64/bin}"
CROSS_COMPILE="${CROSS_COMPILE:-$CROSS_COMPILE_DIR/riscv64-unknown-linux-gnu-}"
LOCALVERSION="${LOCALVERSION:-}"
PATCH_DIR="${PATCH_DIR:-$ROOT/patches/linux-6.18}"

die() {
    echo "[build_linux_6_18_huashan_wsl] $*" >&2
    exit 1
}

require_file() {
    local path="$1"
    [[ -f "$path" ]] || die "required file not found: $path"
}

require_dir() {
    local path="$1"
    [[ -d "$path" ]] || die "required directory not found: $path"
}

require_dir "$LINUX_SOURCE_WINDOWS_DIR"
require_file "${CROSS_COMPILE}gcc"
require_file "$ROOT/configs/linux-6.18-huashan.fragment"
require_file "$ROOT/configs/cv1812h-huashan-pi.dts"

mkdir -p "$WSL_WORKDIR"

if [[ ! -d "$WSL_SOURCE_DIR/.git" ]]; then
    rm -rf "$WSL_SOURCE_DIR"
    git clone --shared --no-checkout "$LINUX_SOURCE_WINDOWS_DIR" "$WSL_SOURCE_DIR"
fi

git -C "$WSL_SOURCE_DIR" checkout -f "$KERNEL_TAG"
git -C "$WSL_SOURCE_DIR" clean -fdx

if compgen -G "$PATCH_DIR/*.patch" >/dev/null; then
    for patch in "$PATCH_DIR"/*.patch; do
        git -C "$WSL_SOURCE_DIR" apply \
            --ignore-space-change \
            --ignore-whitespace \
            "$patch"
    done
fi

cp "$ROOT/configs/cv1812h-huashan-pi.dts" \
    "$WSL_SOURCE_DIR/arch/riscv/boot/dts/sophgo/cv1812h-huashan-pi.dts"

rm -rf "$WSL_BUILD_DIR"
mkdir -p "$WSL_BUILD_DIR"
mkdir -p "$ARTIFACT_DIR"

make -C "$WSL_SOURCE_DIR" \
    ARCH=riscv \
    CROSS_COMPILE="$CROSS_COMPILE" \
    LOCALVERSION="$LOCALVERSION" \
    O="$WSL_BUILD_DIR" \
    defconfig

"$WSL_SOURCE_DIR/scripts/kconfig/merge_config.sh" \
    -m \
    -O "$WSL_BUILD_DIR" \
    "$WSL_BUILD_DIR/.config" \
    "$ROOT/configs/linux-6.18-huashan.fragment"

make -C "$WSL_SOURCE_DIR" \
    ARCH=riscv \
    CROSS_COMPILE="$CROSS_COMPILE" \
    LOCALVERSION="$LOCALVERSION" \
    O="$WSL_BUILD_DIR" \
    olddefconfig

make -C "$WSL_SOURCE_DIR" \
    ARCH=riscv \
    CROSS_COMPILE="$CROSS_COMPILE" \
    LOCALVERSION="$LOCALVERSION" \
    O="$WSL_BUILD_DIR" \
    -j"$(nproc)" \
    Image.gz \
    dtbs

cp "$WSL_BUILD_DIR/arch/riscv/boot/Image.gz" "$ARTIFACT_DIR/"
cp "$WSL_BUILD_DIR/arch/riscv/boot/dts/sophgo/cv1812h-huashan-pi.dtb" "$ARTIFACT_DIR/"
cp "$WSL_BUILD_DIR/.config" "$ARTIFACT_DIR/linux-6.18-huashan.config"
cp "$WSL_BUILD_DIR/System.map" "$ARTIFACT_DIR/"
cp "$ROOT/configs/cv1812h-huashan-pi.dts" "$ARTIFACT_DIR/cv1812h-huashan-pi.audio-patched.dts"

"$ROOT/scripts/pack_huashan_fit_wsl.sh"

echo "[build_linux_6_18_huashan_wsl] artifacts written to $ARTIFACT_DIR"
