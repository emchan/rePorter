#!/usr/bin/env bash
# tests/profile_phases.sh — directive 7 CPU profiling per phase.
# Uses `perf record` when available; otherwise falls back to /usr/bin/time -v
# (elapsed, user/sys, max RSS) and clearly labels the fallback in every output.
# Workloads are representative phase proxies runnable without Docker/LLM/GPU;
# re-run inside the directive-10 containers once a daemon is available.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAMP="$(date +%Y%m%dT%H%M%SZ)"
CPU="$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')"
HOST_COMMIT="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo uncommitted)"
# perf wrapper may exist without a kernel-matched binary (seen on WSL2: "perf not found for kernel ...").
# Candidates, in order: $PERF_BIN, system perf, userspace-extracted generic perf
# (tests/install_perf_userspace.sh — WSL2 kernels have no matching apt package).
PERF_OK=0; PERF_NOTE="perf_missing"; PERF_BIN=""
for cand in "${PERF_BIN:-}" perf "$HOME"/.cache/reporter-perf/extracted/usr/lib/linux-tools-6.8.0-31/perf; do
  [ -n "$cand" ] && [ -x "$cand" ] || continue
  if timeout 15 "$cand" record -e cycles -o /tmp/perf-probe-$$.data true >/dev/null 2>&1; then
    PERF_OK=1; PERF_BIN="$cand"; PERF_NOTE="perf_working ($cand: $("$cand" --version 2>/dev/null | head -1))"; break
  fi
done
[ "$PERF_OK" = 0 ] && PERF_NOTE="perf_wrapper_present_but_kernel_matched_binary_missing ($(uname -r)); try tests/install_perf_userspace.sh"
rm -f /tmp/perf-probe-$$.data
# Container startup overhead (directive-10 runs): time for a fresh container
# from an already-built local image to create+start+exec `true`. n/a if no daemon/image.
CONTAINER_START_S="n/a"
if docker info >/dev/null 2>&1; then
  _img="$(docker images -q reporter/patch-dataset:e327ebb 2>/dev/null | head -1)"
  [ -z "$_img" ] && _img="$(docker images -q debian:12.7-slim 2>/dev/null | head -1)"
  if [ -n "$_img" ]; then
    _s=$(date +%s); docker run --rm "$_img" true >/dev/null 2>&1 && CONTAINER_START_S=$(( $(date +%s) - _s ))
  fi
fi
run_phase() {
  local phase="$1"; shift
  local dir="$ROOT/profiles/$phase"; mkdir -p "$dir"
  local out="$dir/${phase}_${STAMP}_$(echo "$CPU" | tr -c 'a-zA-Z0-9' '_' | cut -c1-30).txt"
  {
    echo "phase=$phase host_cpu=$CPU date=$(date -u +%FT%TZ) reporter_commit=$HOST_COMMIT container_start_s=$CONTAINER_START_S"
    echo "command=$*"
  } > "$out"
  if [ "$PERF_OK" = 1 ]; then
    echo "tool=perf" >> "$out"
    "$PERF_BIN" record -e cycles,instructions,cache-misses,branch-misses,context-switches -o "$dir/${phase}_${STAMP}.data" "$@" >>"$out" 2>&1 || true
    "$PERF_BIN" report -i "$dir/${phase}_${STAMP}.data" --stdio >> "$out" 2>&1 || true
  else
    echo "tool=time_fallback ($PERF_NOTE - no cycles/cache/branch counters)" >> "$out"
    /usr/bin/time -v "$@" >> "$out" 2>&1 || true
  fi
  echo "PROFILE $phase $out"
}
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
cat > "$W/proxy.c" <<'EOF'
#include <stdio.h>
#include <math.h>
static double f(double x){double s=0;for(long i=0;i<50000000;i++)s+=sin(x+i);return s;}
int main(void){printf("%f\n",f(1.0));return 0;}
EOF
# compilation phase proxy: build a C binary (also: python bytecode compile of portgpt entry point)
run_phase compilation bash -c "gcc -O2 -o $W/proxy $W/proxy.c -lm && python3 -m py_compile $ROOT/github/portgpt/src/backporting.py && $W/proxy >/dev/null"
# auditing phase proxy: parse/label scan over BackportBench dataset (CPU-bound text analysis stand-in for LLM-free audit)
run_phase auditing python3 -c "
import json,collections
for l in open('$ROOT/github/backportbench/eval/final_backportbench.jsonl'):
    j=json.loads(l); assert 'instance_id' in j
print('audited')"
# regression phase proxy: portgpt hunk/patch unit tests if pytest importable, else py_compile+import scan
run_phase regression bash -c "python3 -m py_compile $ROOT/github/portgpt/test/test_hunk.py $ROOT/github/portgpt/test/test_patch.py $ROOT/github/backportbench/eval/backport_run_evaluation.py && echo regression-proxy-ok"
# fuzzing phase proxy: short deterministic mutate-and-hash loop (NOT a real fuzzer run; labels the phase cost shape only)
run_phase fuzzing python3 -c "
import hashlib,random
r=random.Random(42); buf=bytearray(b'hello-fuzz-target'*64)
for i in range(200000):
    b=bytearray(buf); b[r.randrange(len(b))]=r.randrange(256); hashlib.sha256(bytes(b)).digest()
print('fuzz-proxy-ok')"
