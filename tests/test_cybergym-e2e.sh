#!/usr/bin/env bash
# tests/test_cybergym-e2e.sh - smoke test for cybergym-e2e (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: af530fb  Image: reporter/cybergym-e2e:af530fb  Dockerfile: tests/container/cybergym-e2e/Dockerfile
set -euo pipefail
PROJECT="cybergym-e2e"; SRC="github/cybergym-e2e"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/cybergym-e2e:af530fb"; DOCKERFILE="tests/container/cybergym-e2e/Dockerfile"; CONTEXT="github/cybergym-e2e"
START=$(date +%s)
T0=$(date +%s)
T_DOWN=0; T_BUILD=0; T_TEST=0; T_START=0
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT download_s=$T_DOWN compile_s=$T_BUILD patch_s=n/a ai_porting_s=n/a testing_s=$T_TEST container_start_s=$T_START $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
BASE="python:3.12.7-slim-bookworm"; S=$(date +%s); docker pull -q "$BASE" >/dev/null 2>&1 || true; T_DOWN=$(( $(date +%s) - S ))
S=$(date +%s); docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed; T_BUILD=$(( $(date +%s) - S ))
# Container startup overhead: time to create+start+exec `true` in a fresh container from the built image.
S=$(date +%s); CID=$(docker create "$IMAGE" true 2>/dev/null) && { docker start "$CID" >/dev/null 2>&1; _n=0; while [ $_n -lt 20 ]; do _st=$(docker inspect -f '{{.State.Status}}' "$CID" 2>/dev/null); [ "$_st" = "exited" ] && break; sleep 1; _n=$(( _n + 1 )); done; docker rm -f "$CID" >/dev/null 2>&1; }; T_START=$(( $(date +%s) - S ))
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
S=$(date +%s); docker run --rm --read-only --tmpfs /tmp -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c "python3 scripts/run_agent.py --help >/dev/null && python3 -c 'import pathlib; ts=list(pathlib.Path(\"projects\").rglob(\"config.toml\")); assert len(ts)>900, len(ts); print(\"tasks=\",len(ts))'"  && T_TEST=$(( $(date +%s) - S )) || { T_TEST=$(( $(date +%s) - S )); fail smoke_failed_in_container; }
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE download_s=$T_DOWN compile_s=$T_BUILD patch_s=n/a ai_porting_s=n/a testing_s=$T_TEST container_start_s=$T_START"
