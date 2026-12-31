#!/usr/bin/env bash
# tests/test_patch-dataset.sh - smoke test for patch-dataset (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: e327ebb  Image: reporter/patch-dataset:e327ebb  Dockerfile: tests/container/patch-dataset/Dockerfile
set -euo pipefail
PROJECT="patch-dataset"; SRC="github/patch-dataset"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/patch-dataset:e327ebb"; DOCKERFILE="tests/container/patch-dataset/Dockerfile"; CONTEXT="github/patch-dataset"
START=$(date +%s)
T0=$(date +%s)
T_DOWN=0; T_BUILD=0; T_TEST=0; T_START=0
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT download_s=$T_DOWN compile_s=$T_BUILD patch_s=n/a ai_porting_s=n/a testing_s=$T_TEST container_start_s=$T_START $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
BASE="debian:12.7-slim"; S=$(date +%s); docker pull -q "$BASE" >/dev/null 2>&1 || true; T_DOWN=$(( $(date +%s) - S ))
S=$(date +%s); docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed; T_BUILD=$(( $(date +%s) - S ))
# Container startup overhead: time to create+start+exec `true` in a fresh container from the built image.
S=$(date +%s); CID=$(docker create "$IMAGE" true 2>/dev/null) && { docker start "$CID" >/dev/null 2>&1; _n=0; while [ $_n -lt 20 ]; do _st=$(docker inspect -f '{{.State.Status}}' "$CID" 2>/dev/null); [ "$_st" = "exited" ] && break; sleep 1; _n=$(( _n + 1 )); done; docker rm -f "$CID" >/dev/null 2>&1; }; T_START=$(( $(date +%s) - S ))
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
S=$(date +%s); docker run --rm --read-only --tmpfs /tmp -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c "python3 -c 'import pathlib; cs=list(pathlib.Path(\"/src\").rglob(\"config.yml\")); assert len(cs)>1000, len(cs); assert all(\"project:\" in c.read_text(errors=\"ignore\") and \"target_release:\" in c.read_text(errors=\"ignore\") for c in cs[:50]); print(\"configs=\",len(cs))'"  && T_TEST=$(( $(date +%s) - S )) || { T_TEST=$(( $(date +%s) - S )); fail smoke_failed_in_container; }
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE download_s=$T_DOWN compile_s=$T_BUILD patch_s=n/a ai_porting_s=n/a testing_s=$T_TEST container_start_s=$T_START"
