#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_ROOT="${WORKSPACE_ROOT:-$(cd "$ROOT/../.." && pwd)}"

ARTIFACT_DIR="${ARTIFACT_DIR:-$WORKSPACE_ROOT/artifacts/linux-6.18-huashan}"
WORKDIR="${WORKDIR:-$HOME/cv1812h-mainline-test}"
PKG_DIR="${PKG_DIR:-$WORKDIR/fit-linux-6.18-huashan}"
MKIMAGE="${MKIMAGE:-$WORKSPACE_ROOT/work/third_party/u-boot-2021.10/build/cv1812h_wevb_0007a_emmc_huashan/tools/mkimage}"

die() {
    echo "[pack_huashan_fit_wsl] $*" >&2
    exit 1
}

require_file() {
    local path="$1"
    [[ -f "$path" ]] || die "required file not found: $path"
}

require_file "$ARTIFACT_DIR/Image.gz"
require_file "$ARTIFACT_DIR/cv1812h-huashan-pi.dtb"
require_file "$ROOT/configs/huashan-mainline-6.18.its"
require_file "$MKIMAGE"

rm -rf "$PKG_DIR"
mkdir -p "$PKG_DIR"

cp "$ARTIFACT_DIR/Image.gz" "$PKG_DIR/"
cp "$ARTIFACT_DIR/cv1812h-huashan-pi.dtb" "$PKG_DIR/"
cp "$ROOT/configs/huashan-mainline-6.18.its" "$PKG_DIR/"

(
    cd "$PKG_DIR"
    "$MKIMAGE" -f huashan-mainline-6.18.its ramboot-mainline-6.18.itb
)

cp "$PKG_DIR/ramboot-mainline-6.18.itb" "$ARTIFACT_DIR/"
echo "[pack_huashan_fit_wsl] wrote $ARTIFACT_DIR/ramboot-mainline-6.18.itb"
