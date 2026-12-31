#!/usr/bin/env bash
# tests/test_portgpt.sh - smoke test for portgpt (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: c437600  Image: reporter/portgpt:c437600  Dockerfile: github/portgpt/Dockerfile
set -euo pipefail
PROJECT="portgpt"; SRC="github/portgpt"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/portgpt:c437600"; DOCKERFILE="github/portgpt/Dockerfile"; CONTEXT="github/portgpt"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c 'python3 -m py_compile src/backporting.py && python3 -m pytest test/test_hunk.py test/test_patch.py -q' || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
