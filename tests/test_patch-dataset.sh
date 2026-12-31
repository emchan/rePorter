#!/usr/bin/env bash
# tests/test_patch-dataset.sh - smoke test for patch-dataset (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: e327ebb  Image: reporter/patch-dataset:e327ebb  Dockerfile: tests/container/patch-dataset/Dockerfile
set -euo pipefail
PROJECT="patch-dataset"; SRC="github/patch-dataset"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/patch-dataset:e327ebb"; DOCKERFILE="tests/container/patch-dataset/Dockerfile"; CONTEXT="github/patch-dataset"
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c "python3 -c 'import pathlib; cs=list(pathlib.Path(\"/src\").rglob(\"config.yml\")); assert len(cs)>1000, len(cs); assert all(\"project:\" in c.read_text(errors=\"ignore\") and \"target_release:\" in c.read_text(errors=\"ignore\") for c in cs[:50]); print(\"configs=\",len(cs))'" || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
