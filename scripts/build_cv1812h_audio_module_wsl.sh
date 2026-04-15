#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_ROOT="${WORKSPACE_ROOT:-$(cd "$ROOT/../.." && pwd)}"

KERNEL_SOURCE_DIR="${KERNEL_SOURCE_DIR:-$HOME/cv1812h-mainline-test/linux-6.18-src}"
KERNEL_BUILD_DIR="${KERNEL_BUILD_DIR:-$HOME/cv1812h-mainline-test/out-linux-6.18-huashan}"
AUDIO_PORT_DIR="${AUDIO_PORT_DIR:-$WORKSPACE_ROOT/work/ports/linux-6.18-cv1812h/audio}"
ARTIFACT_DIR="${ARTIFACT_DIR:-$WORKSPACE_ROOT/artifacts/linux-6.18-huashan}"
CROSS_COMPILE_DIR="${CROSS_COMPILE_DIR:-$WORKSPACE_ROOT/work/third_party/host-tools/gcc/riscv64-linux-x86_64/bin}"
CROSS_COMPILE="${CROSS_COMPILE:-$CROSS_COMPILE_DIR/riscv64-unknown-linux-gnu-}"
LOCALVERSION="${LOCALVERSION:-}"

die() {
    echo "[build_cv1812h_audio_module_wsl] $*" >&2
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

require_dir "$KERNEL_SOURCE_DIR"
require_dir "$KERNEL_BUILD_DIR"
require_dir "$AUDIO_PORT_DIR"
require_file "${CROSS_COMPILE}gcc"

mkdir -p "$ARTIFACT_DIR"

make -C "$KERNEL_SOURCE_DIR" \
    modules_prepare \
    O="$KERNEL_BUILD_DIR" \
    ARCH=riscv \
    CROSS_COMPILE="$CROSS_COMPILE" \
    LOCALVERSION="$LOCALVERSION"

if [[ -f "$KERNEL_BUILD_DIR/vmlinux.symvers" ]]; then
    cp "$KERNEL_BUILD_DIR/vmlinux.symvers" "$KERNEL_BUILD_DIR/Module.symvers"
fi

make -C "$AUDIO_PORT_DIR" \
    clean \
    KERNEL_DIR="$KERNEL_BUILD_DIR" \
    ARCH=riscv \
    CROSS_COMPILE="$CROSS_COMPILE" \
    LOCALVERSION="$LOCALVERSION" \
    >/dev/null 2>&1 || true

(
    cd "$AUDIO_PORT_DIR"
    unset KBUILD_EXTRA_SYMBOLS
    make \
        V=1 \
        KERNEL_DIR="$KERNEL_BUILD_DIR" \
        ARCH=riscv \
        CROSS_COMPILE="$CROSS_COMPILE" \
        LOCALVERSION="$LOCALVERSION"
)

cp "$AUDIO_PORT_DIR/cv1812h_audio.ko" "$ARTIFACT_DIR/"
cp "$AUDIO_PORT_DIR/Module.symvers" "$ARTIFACT_DIR/cv1812h-audio.Module.symvers"

echo "[build_cv1812h_audio_module_wsl] wrote $ARTIFACT_DIR/cv1812h_audio.ko"
