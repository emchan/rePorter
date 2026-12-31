#!/usr/bin/env bash
# tests/test_backportbench.sh - smoke test for backportbench (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: a7bb4ed  Image: reporter/backportbench:a7bb4ed  Dockerfile: tests/container/backportbench/Dockerfile
set -euo pipefail
PROJECT="backportbench"; SRC="github/backportbench"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/backportbench:a7bb4ed"; DOCKERFILE="tests/container/backportbench/Dockerfile"; CONTEXT="github/backportbench"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c "python3 eval/backport_run_evaluation.py --help >/dev/null && python3 -c 'import json; ls=open(\"eval/final_backportbench.jsonl\").read().splitlines(); assert len(ls)==202, len(ls); [json.loads(l) for l in ls]; print(\"instances=202\")'" || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
