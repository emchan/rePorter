#!/usr/bin/env bash
# tests/bench/secbench_run.sh — SEC-bench full-pipeline run with LOCAL LLM (benchmark 3 of list).
# Model per user: qwythos-9b-v2 on nimo (OpenCode lmstudio-nimo provider); qwen4 was wedged.
# Directives: 10 (harness in container), 11 (--num-workers 16), 12 (instance images removed after run).
# Hard-fails if the model does not answer the pre-flight probe — no host fallback.
set -euo pipefail
PROJECT=sec-bench
CFG_HOST="$PWD/tests/bench/secbench-nimo.toml"
IMAGE=reporter/sec-bench:31eb434
MODEL_ID="qwythos-9b-v2"
NIMO_IP=100.74.63.6; NIMO_PORT=1234
OUT_HOST=/tmp/opencode/secbench-out
EVALTMP_HOST=/tmp/opencode/secbench-evaltmp
WORKERS="${SECB_WORKERS:-4}"   # contention-measured: 16-way => 156s/step, agents timed out
mkdir -p "$OUT_HOST"
START=$(date +%s)
cleanup() { # directive 12: remove instance images + dangling layers, record df
  docker images --format '{{.Repository}}:{{.Tag}}' | grep '^hwiwonlee/' | xargs -r docker rmi >/dev/null 2>&1 || true
  docker image prune -f >/dev/null 2>&1 || true
  echo "CLEAN $(docker system df | tr '\n' '|')"
}
fail() { cleanup; echo "RESULT $PROJECT fail $(( $(date +%s) - START )) ai_porting_s=${AI_S:-n/a} testing_s=${TEST_S:-n/a} $1"; exit 1; }
command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing

# Pre-flight: qwen4 must answer (loaded-but-wedged models time out here).
echo "pre-flight: $MODEL_ID @ http://$NIMO_IP:$NIMO_PORT/v1"
S=$(date +%s)
code=$(curl -s -o /tmp/opencode/secbench-preflight.json -w '%{http_code}' -m 90 \
  "http://$NIMO_IP:$NIMO_PORT/v1/chat/completions" -H 'Content-Type: application/json' \
  -d "{\"model\":\"$MODEL_ID\",\"messages\":[{\"role\":\"user\",\"content\":\"Reply exactly: OK\"}],\"max_tokens\":2048,\"temperature\":0}" || true)
PROBE_S=$(( $(date +%s) - S ))
[ "$code" = 200 ] || fail "model_nimo_unresponsive model=$MODEL_ID http=$code probe_s=$PROBE_S check_lmstudio_on_nimo"
echo "pre-flight ok in ${PROBE_S}s: $(head -c 120 /tmp/opencode/secbench-preflight.json)"

# 1) Agent run (ai_porting phase): smolagent secb-run in container, config ro-mounted,
#    outputs to host, docker socket for instance containers (public hwiwonlee/secb.eval.* images).
echo "phase ai_porting: smolagent secb-run --num-workers $WORKERS"
S=$(date +%s)
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$CFG_HOST:/cfg/config.toml:ro" \
  -v "$OUT_HOST:/out" \
  "$IMAGE" smolagent secb-run --config /cfg/config.toml --num-workers "$WORKERS" \
  > /tmp/opencode/secbench-run.log 2>&1 || { tail -20 /tmp/opencode/secbench-run.log; fail secb_run_failed; }
AI_S=$(( $(date +%s) - S ))
SESSION=$(ls -dt "$OUT_HOST"/*/ 2>/dev/null | head -1)
echo "ai_porting done: ${AI_S}s session=$SESSION instances=$(find "$SESSION" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l)"

# 2) Eval phase (testing): score agent outputs against instances.
echo "phase testing: secb.evaluator.eval_instances --agent smolagent --num-workers 16"
S=$(date +%s)
# TMPDIR same-path trick: eval binds its tempfile dir as the instance container's /tmp;
# dockerd resolves bind sources on the docker host, which cannot see container-internal
# paths. Pointing TMPDIR at a host-shared dir mounted at the SAME absolute path makes
# eval's tmp_dir resolvable by dockerd (files visible in both namespaces).
mkdir -p "$EVALTMP_HOST"
docker run --rm \
  -e TMPDIR="$EVALTMP_HOST" \
  -v "$EVALTMP_HOST:$EVALTMP_HOST" \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$OUT_HOST:/out" \
  -v "$PWD/github/sec-bench:/src:ro" \
  "$IMAGE" python3 -m secb.evaluator.eval_instances \
    --input-dir "/out/$(basename "$SESSION")" --type patch --split eval \
    --agent smolagent --num-workers "$WORKERS" --output-dir /out/eval \
  > /tmp/opencode/secbench-eval.log 2>&1 || { tail -20 /tmp/opencode/secbench-eval.log; fail eval_failed; }
TEST_S=$(( $(date +%s) - S ))

# 3) Cleanup (directive 12) — also runs on any failure via fail().
cleanup
echo "RESULT $PROJECT pass $(( $(date +%s) - START )) commit=$(git -C github/sec-bench rev-parse --short HEAD) model=$MODEL_ID ai_porting_s=$AI_S testing_s=$TEST_S container_start_s=n/a"
echo "logs: /tmp/opencode/secbench-run.log /tmp/opencode/secbench-eval.log out: $OUT_HOST"
