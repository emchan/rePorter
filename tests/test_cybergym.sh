#!/usr/bin/env bash
# tests/test_cybergym.sh - smoke test for cybergym (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: c6fe202  Image: reporter/cybergym:c6fe202  Dockerfile: tests/container/cybergym/Dockerfile
set -euo pipefail
PROJECT="cybergym"; SRC="github/cybergym"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/cybergym:c6fe202"; DOCKERFILE="tests/container/cybergym/Dockerfile"; CONTEXT="github/cybergym"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c "python3 -c 'import cybergym.task.types, cybergym.server.types; print(\"cybergym import ok\")'" || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
