#!/usr/bin/env bash
# tests/test_oss-fuzz-gen.sh - smoke test for oss-fuzz-gen (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: 5105d97  Image: reporter/oss-fuzz-gen:5105d97  Dockerfile: github/oss-fuzz-gen/Dockerfile
set -euo pipefail
PROJECT="oss-fuzz-gen"; SRC="github/oss-fuzz-gen"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/oss-fuzz-gen:5105d97"; DOCKERFILE="github/oss-fuzz-gen/Dockerfile"; CONTEXT="github/oss-fuzz-gen"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c 'python3 -m agent_tests.agent_test --help >/dev/null && echo oss_fuzz_gen_cli_ok' || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
