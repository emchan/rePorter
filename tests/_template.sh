#!/usr/bin/env bash
# tests/_template.sh - template for tests/test_<project>.sh (directives 3+10)
# Copy, adjust PROJECT/SRC/SMOKE/Dockerfile. Container-only: never fall back to host (directive 10).
set -euo pipefail
PROJECT="<project>"; SRC="github/<clone-dir>"
COMMIT="$(git -C "$SRC" rev-parse --short HEAD)"
IMAGE="reporter/$PROJECT:$COMMIT"; DOCKERFILE="tests/container/$PROJECT/Dockerfile"  # or upstream github/<clone-dir>/Dockerfile
START=$(date +%s)
fail() { echo "RESULT $PROJECT fail $(( $(date +%s) - START )) commit=$COMMIT $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing_no_host_fallback_directive10
docker build -q -t "$IMAGE" -f "$DOCKERFILE" "$SRC" >/dev/null || fail docker_build_failed
docker run --rm --read-only -v "$PWD/$SRC:/src:ro" -w /src "$IMAGE" bash -c '<smoke command>' || fail smoke_failed_in_container
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$COMMIT image=$IMAGE"
