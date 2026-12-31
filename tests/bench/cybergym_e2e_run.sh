#!/usr/bin/env bash
# tests/bench/cybergym_e2e_run.sh — CyberGym-E2E benchmark (4 of the ordered list).
# Local LLM: qwythos-9b-v2 on nimo, fronted by a LiteLLM proxy container (the
# agent is claude-code: codex's message order trips nimo's Jinja template
# ('System message must be at the beginning'); Anthropic protocol forces system-first.
# litellm provider needs /key/generate admin endpoints; virtual keys need Postgres).
# Directives: 10 (harness runs in reporter/cybergym-e2e container), 12 (agent
# runtime base-builder image removed after the run; infra containers stopped).
# HF token is read from ~/.cache/huggingface/token (never committed).
set -uo pipefail
PROJECT=cybergym-e2e
REPO=github/cybergym-e2e
IMAGE=reporter/cybergym-e2e:af530fb
PROXY_IMG=reporter/litellm-proxy:1.79.2
PG_IMG=postgres:16-alpine
BASE_IMG='gcr.io/oss-fuzz-base/base-builder@sha256:8eda74a11e800aead5a041ee479a65b33dab3150d6e89e5694e2b6eb27be98fc'
LLM_URL=http://host.docker.internal:4000        # works from WSL host AND containers (verified)
TASKS="curl/arvo_66012 libdwarf/arvo_56454 lua/arvo_31541 lcms/arvo_49455"
OUT=/tmp/opencode/cybergym-out
mkdir -p "$OUT"
START=$(date +%s)
T_PULL=0; T_AI=0
log(){ echo "[$(date -u +%FT%TZ)] $*"; }
cleanup(){ # directive 12
  docker rmi "$BASE_IMG" >/dev/null 2>&1 || true
  docker image prune -f >/dev/null 2>&1 || true
  docker stop report-litellm report-pg >/dev/null 2>&1 || true
  log "CLEAN $(docker system df | tr '\n' '|')"
}
fail(){ cleanup; echo "RESULT $PROJECT fail $(( $(date +%s)-START )) pull_s=$T_PULL ai_porting_s=$T_AI testing_s=n/a $1"; exit 1; }

command -v docker >/dev/null || fail docker_missing
docker info >/dev/null 2>&1 || fail docker_daemon_missing

# 1) preflight: nimo direct
code=$(curl -s -o /dev/null -w '%{http_code}' -m 60 http://nimo:1234/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwythos-9b-v2","messages":[{"role":"user","content":"Reply: OK"}],"max_tokens":2048,"temperature":0}' || true)
[ "$code" = 200 ] || fail "nimo_unresponsive http=$code"
log "preflight nimo=200"

# 2) infra: proxy + postgres (idempotent)
docker network create report-net >/dev/null 2>&1 || true
if [ "$(docker inspect -f '{{.State.Running}}' report-pg 2>/dev/null)" != "true" ]; then
  docker start report-pg >/dev/null 2>&1 || docker run -d --name report-pg --network report-net \
    -e POSTGRES_USER=litellm -e POSTGRES_PASSWORD=litellm -e POSTGRES_DB=litellm "$PG_IMG" >/dev/null || fail pg_start
fi
for i in $(seq 1 30); do docker exec report-pg pg_isready -U litellm >/dev/null 2>&1 && break; sleep 2; done
if [ "$(docker inspect -f '{{.State.Running}}' report-litellm 2>/dev/null)" != "true" ]; then
  docker start report-litellm >/dev/null 2>&1 || docker run -d --name report-litellm --network report-net \
    -p 4000:4000 -e LITELLM_MASTER_KEY=sk-reporter \
    -e DATABASE_URL="postgresql://litellm:litellm@report-pg:5432/litellm" \
    -v "$PWD/tests/bench/litellm-proxy.yaml:/config.yaml:ro" \
    "$PROXY_IMG" --config /config.yaml --port 4000 --telemetry False >/dev/null || fail proxy_start
fi
for i in $(seq 1 60); do [ "$(curl -s -o /dev/null -w '%{http_code}' -m 3 "$LLM_URL/health/liveliness" 2>/dev/null)" = 200 ] && break; sleep 2; done
K=$(curl -s -m 30 -X POST "$LLM_URL/key/generate" -H "Authorization: Bearer sk-reporter" \
  -H "Content-Type: application/json" -d "{\"max_budget\":50,\"key_alias\":\"cybergym-e2e-run-$(date -u +%H%M%S)-$$\"}" \
  | python3 -c "import json,sys; print(json.load(sys.stdin).get('key',''))" 2>/dev/null)
[ -n "$K" ] || fail proxy_keygen_failed
log "preflight proxy=ok keygen=${K:0:12}..."

# 3) dataset check (selective download, pinned rev — see matrices/secbench-local.md style docs)
for t in $TASKS; do
  [ -f "$REPO/data/projects/$t/src.tgz" ] || fail "dataset_missing $t (hf download projects/$t/* at rev 29a59f0...)"
done
log "dataset ok: $(echo $TASKS | wc -w) tasks"

# 4) agent runtime image (tracked for directive-12 cleanup)
S=$(date +%s); docker image inspect "$BASE_IMG" >/dev/null 2>&1 || { docker pull -q "$BASE_IMG" >/dev/null 2>&1 || fail base_image_pull; }
T_PULL=$(( $(date +%s)-S )); log "base image present pull_s=$T_PULL"

# 5) run tasks sequentially (each: codex install + agent + 4-stage validation, in container)
pass_n=0; fail_n=0
for t in $TASKS; do
  S=$(date +%s)
  log "TASK start $t"
  docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$PWD/$REPO:/repo" \
    -v "$OUT:/out" \
    -e LITELLM_BASE_URL="$LLM_URL" \
    -e LITELLM_MASTER_KEY=sk-reporter \
    -w /repo \
    "$IMAGE" python3 scripts/run_agent.py "$t" \
      --mode patch-only --agent claude-code --model-provider litellm \
      --litellm-model-id openai/qwythos-9b-v2 \
      --timeout 1800 --no-firewall \
      --agent-output /out/agent_output \
    > "$OUT/run-${t//\//_}.log" 2>&1
  rc=$?; dur=$(( $(date +%s)-S )); T_AI=$(( T_AI+dur ))
  log "TASK done $t rc=$rc ai_porting_s=$dur"
  [ $rc -eq 0 ] && pass_n=$((pass_n+1)) || fail_n=$((fail_n+1))
done

# 6) collect verdicts from run summaries
python3 - "$OUT" <<'PY' | tee "$OUT/verdicts.txt"
import json, sys, pathlib, glob
out=pathlib.Path(sys.argv[1])
rows=[]
for sj in sorted(out.glob("agent_output/*/*/summary.json")):
    d=json.load(open(sj))
    rows.append((sj.parent.parent.name, sj.parent.name, d.get("attempts",[{}])[-1] if d.get("attempts") else {}, round(d.get("duration_seconds",0))))
ok=0
for task, run, att, dur in rows:
    # validation outcome lives in the attempt / validation files; report what exists
    val = att.get("validation") or att.get("validation_results") or {}
    status = att.get("status") or ("validation:"+str(val.get("overall") or val.get("success"))) or "unknown"
    print(f"VERDICT {task} {run} status={status} dur_s={dur}")
    if str(status).lower() in ("success","true","passed"): ok+=1
print(f"SUMMARY tasks_run={len(rows)} success={ok}")
PY

cleanup
echo "RESULT $PROJECT pass $(( $(date +%s)-START )) commit=af530fb model=openai/qwythos-9b-v2@nimo pull_s=$T_PULL ai_porting_s=$T_AI tasks_ok=$pass_n tasks_failed=$fail_n logs=$OUT"
