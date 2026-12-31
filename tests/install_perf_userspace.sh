#!/usr/bin/env bash
# tests/install_perf_userspace.sh — get a working perf without sudo.
# The /usr/bin/perf wrapper demands a kernel-matched binary
# (linux-tools-<running-kernel>), which does not exist in Ubuntu repos for the
# Microsoft WSL2 kernel (6.18.58.1-microsoft-standard-WSL2). A generic
# linux-tools perf binary works fine in userspace (perf_event ABI compatible):
# verify with `perf stat -e cycles -- true`. This script downloads the .deb
# and extracts it under ~/.cache/reporter-perf/ (no root needed).
set -euo pipefail
DEST="${REPORTER_PERF_HOME:-$HOME/.cache/reporter-perf}"
PKG="linux-tools-6.8.0-31"
mkdir -p "$DEST/pkg"
cd "$DEST/pkg"
[ -f "${PKG}"_*.deb ] 2>/dev/null || apt-get download "$PKG"
rm -rf "$DEST/extracted"; mkdir -p "$DEST/extracted"
dpkg-deb -x "${PKG}"_*.deb "$DEST/extracted"
PERF_BIN="$(find "$DEST/extracted" -path '*linux-tools-6.8.0-31/perf' -type f | head -1)"
echo "PERF_BIN=$PERF_BIN"
"$PERF_BIN" --version
timeout 30 "$PERF_BIN" stat -e cycles,instructions,cache-misses,branch-misses -- true >/dev/null 2>&1 \
  && echo "RESULT perf-userspace counters_ok" || { echo "RESULT perf-userspace counters_failed"; exit 1; }
