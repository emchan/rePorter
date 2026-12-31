#!/usr/bin/env bash
# tests/test_oss-fuzz-gen.sh - smoke test for oss-fuzz-gen (directives 3+10: container-only, no host fallback)
# Pinned upstream commit: 5105d97  Image: reporter/oss-fuzz-gen:5105d97  Dockerfile: github/oss-fuzz-gen/Dockerfile
set -euo pipefail
PROJECT="oss-fuzz-gen"; SRC="github/oss-fuzz-gen"; COMMIT="$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)"
IMAGE="reporter/oss-fuzz-gen:5105d97"; DOCKERFILE="github/oss-fuzz-gen/Dockerfile"; CONTEXT="github/oss-fuzz-gen"
START=$(date +%s)
T0=$(date +%s)
T_DOWN=0; T_BUILD=0; T_TEST=0; T_START=0
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT download_s=$T_DOWN compile_s=$T_BUILD patch_s=n/a ai_porting_s=n/a testing_s=$T_TEST container_start_s=$T_START $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
# Build (cached/idempotent). Upstream Dockerfile preferred where one exists.
BASE="debian:12"; S=$(date +%s); docker pull -q "$BASE" >/dev/null 2>&1 || true; T_DOWN=$(( $(date +%s) - S ))
S=$(date +%s); docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$CONTEXT" >/dev/null || fail docker_build_failed; T_BUILD=$(( $(date +%s) - S ))
# Container startup overhead: time to create+start+exec `true` in a fresh container from the built image.
S=$(date +%s); CID=$(docker create "$IMAGE" true 2>/dev/null) && { docker start "$CID" >/dev/null 2>&1; _n=0; while [ $_n -lt 20 ]; do _st=$(docker inspect -f '{{.State.Status}}' "$CID" 2>/dev/null); [ "$_st" = "exited" ] && break; sleep 1; _n=$(( _n + 1 )); done; docker rm -f "$CID" >/dev/null 2>&1; }; T_START=$(( $(date +%s) - S ))
# Smoke command runs in container; source mounted READ-ONLY at /src (directive 10).
S=$(date +%s); docker run --rm --read-only --tmpfs /tmp --entrypoint bash -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" -c '/venv/bin/python3 -m agent_tests.agent_test --help >/dev/null && echo oss_fuzz_gen_cli_ok'  && T_TEST=$(( $(date +%s) - S )) || { T_TEST=$(( $(date +%s) - S )); fail smoke_failed_in_container; }
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE download_s=$T_DOWN compile_s=$T_BUILD patch_s=n/a ai_porting_s=n/a testing_s=$T_TEST container_start_s=$T_START"
