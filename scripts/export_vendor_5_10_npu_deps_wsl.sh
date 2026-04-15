#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_ROOT="${WORKSPACE_ROOT:-$(cd "$ROOT/../.." && pwd)}"

VENDOR_KERNEL_GIT="${VENDOR_KERNEL_GIT:-$WORKSPACE_ROOT/work/third_party/linux_5.10}"
DEST_DIR="${DEST_DIR:-$WORKSPACE_ROOT/work/ports/linux-6.18-cv1812h/legacy-deps}"

die() {
    echo "[export_vendor_5_10_npu_deps_wsl] $*" >&2
    exit 1
}

require_dir() {
    local path="$1"
    [[ -d "$path" ]] || die "required directory not found: $path"
}

require_dir "$VENDOR_KERNEL_GIT"
require_dir "$VENDOR_KERNEL_GIT/.git"

mkdir -p "$DEST_DIR"
rm -rf "$DEST_DIR/drivers"

git -C "$VENDOR_KERNEL_GIT" archive --format=tar HEAD \
    drivers/staging/android/ion \
    drivers/staging/android/uapi/ion.h \
    drivers/staging/android/uapi/ion_cvitek.h \
    drivers/tee/tee_cv_private.c \
    drivers/tee/tee_cv_private.h | tar -xf - -C "$DEST_DIR"

echo "[export_vendor_5_10_npu_deps_wsl] exported vendor ion/tee dependencies to $DEST_DIR"
