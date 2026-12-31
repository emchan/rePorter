#!/usr/bin/env bash
# tests/qemu_check.sh — directive 4: QEMU availability + -cpu surface inventory (functional smoke only, not assurance)
set -uo pipefail
for b in qemu-system-x86_64 qemu-system-aarch64 qemu-aarch64 qemu-arm qemu-riscv64; do
  if command -v "$b" >/dev/null 2>&1; then echo "QEMU $b present $("$b" --version 2>/dev/null | head -1)";
  elif [ -x "$HOME/.cache/reporter-qemu/extracted/usr/bin/$b" ]; then echo "QEMU $b present-userspace-extract $("$HOME/.cache/reporter-qemu/extracted/usr/bin/$b" --version 2>/dev/null | head -1)";
  else echo "QEMU $b MISSING"; fi
done
# Functional user-mode smoke (if extracted busybox roots exist, e.g. from
# `docker export` of busybox:latest --platform linux/arm64|linux/riscv64):
[ -x /tmp/opencode/arm64root/bin/busybox ] && qemu-aarch64 -L /tmp/opencode/arm64root /tmp/opencode/arm64root/bin/busybox uname -m | sed 's/^/AARCH64_SMOKE /'
[ -x /tmp/opencode/rvroot/bin/busybox ] && qemu-riscv64 -L /tmp/opencode/rvroot /tmp/opencode/rvroot/bin/busybox uname -m | sed 's/^/RISCV64_SMOKE /'
if command -v qemu-system-x86_64 >/dev/null; then qemu-system-x86_64 -cpu help 2>&1 | head -40; fi
echo "RESULT qemu-check done $(date -u +%FT%TZ) host=$(uname -m) cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ //')"
