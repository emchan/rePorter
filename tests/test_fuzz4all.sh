#!/usr/bin/env bash
# tests/test_fuzz4all.sh - smoke test for fuzz4all (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: 0bf42fe  Image: reporter/fuzz4all:0bf42fe  Dockerfile: tests/container/fuzz4all/Dockerfile
set -euo pipefail
PROJECT="fuzz4all"; SRC="github/fuzz4all"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/fuzz4all:0bf42fe"; DOCKERFILE="tests/container/fuzz4all/Dockerfile"; CONTEXT="github/fuzz4all"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c "python3 -c 'import Fuzz4All.fuzz, Fuzz4All.model; print(\"fuzz4all import ok\")'" || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
