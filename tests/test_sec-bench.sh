#!/usr/bin/env bash
# tests/test_sec-bench.sh - smoke test for sec-bench (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: 31eb434  Image: reporter/sec-bench:31eb434  Dockerfile: tests/container/sec-bench/Dockerfile
set -euo pipefail
PROJECT="sec-bench"; SRC="github/sec-bench"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/sec-bench:31eb434"; DOCKERFILE="tests/container/sec-bench/Dockerfile"; CONTEXT="github/sec-bench"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c 'python3 -m secb.evaluator.eval_instances --help >/dev/null && python3 -m secb.preprocessor.seed --help >/dev/null && echo secb_cli_ok' || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
