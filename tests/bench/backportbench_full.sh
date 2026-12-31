#!/usr/bin/env bash
# tests/bench/backportbench_full.sh — full 202-instance BackportBench groundtruth run.
# Directives: 5/6 (full benchmark), 11 (workers=16 = one thread per logical core),
# 12 (chunked pull -> eval -> rmi; instance images cleaned after each chunk and at end).
#
# Space policy: the Docker VM previously failed around ~146 GB used. Each pull chunk
# stops when VM usage crosses VM_GUARD_BYTES (~120 GB), and every chunk's instance
# images are removed right after its evaluation, so peak usage stays bounded.
set -uo pipefail
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
WORK=/tmp/opencode/bbench
CHUNK_MAX=20                       # max images per pull chunk
VM_GUARD_BYTES=120000000000        # ~120 GB: stop pulling a chunk above this
WORKERS=16                         # directive 11: one thread per logical core (8 physical / 16 logical)
EVAL_IMG=reporter/backportbench:a7bb4ed
HELPER_IMG=reporter/patch-dataset:e327ebb
mkdir -p "$WORK/reports" "$WORK/logs"
LOG="$WORK/logs/full-run.log"
log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$LOG"; }

# Fresh evaluator copy (survives /tmp wipes) + patch upstream timeout-handler bug
# (args.model / args.eco do not exist -> AttributeError kills the run on any timeout).
rm -rf "$WORK/eval"
cp -r "$REPO/github/backportbench/eval" "$WORK/eval"
sed -i 's/if args.model and args.eco:/if True:  # patched: args has no .model\/.eco (upstream bug)/' \
  "$WORK/eval/backport_run_evaluation.py"

# instance_id<TAB>image manifest
python3 - > "$WORK/manifest.tsv" <<'PY'
import json
for l in open('/tmp/opencode/bbench/eval/final_backportbench.jsonl'):
    j = json.loads(l); iid = j['instance_id']
    repo, _, line = iid.rpartition('_')
    print(f"{iid}\tbackportbench/{repo}:{line}")
PY
ALL_N=$(wc -l < "$WORK/manifest.tsv")
: > "$WORK/done.txt"
log "start full run: $ALL_N instances, workers=$WORKERS chunk_max=$CHUNK_MAX guard=$VM_GUARD_BYTES"

vm_used() { docker run --rm "$HELPER_IMG" df -B1 / 2>/dev/null | awk 'NR==2{print $3}'; }

run_chunk() { # $1=name $2=patch_list json
  local name="$1"
  local plist="$2"
  local out="$WORK/out-$name"
  rm -rf "$out"
  local S=$(date +%s) rc
  timeout 3600 docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$WORK/eval:/work/eval" -v "$plist:/work/plist.json:ro" -v "$WORK:/work/outbase" \
    -w /work/eval "$EVAL_IMG" \
    python3 backport_run_evaluation.py --mode groundtruth \
      --patch_list /work/plist.json --output_path "/work/outbase/out-$name" --workers "$WORKERS" \
    > "$WORK/logs/eval-$name.log" 2>&1
  rc=$?
  cp "$out/report.json" "$WORK/reports/$name.json" 2>/dev/null || true
  local summary
  summary=$(python3 - "$WORK/reports/$name.json" <<'PY' 2>/dev/null || echo report_missing
import json,sys
try:
    r=json.load(open(sys.argv[1]))
    print(f"success={len(r['backport_success'])} apply_fail={r['apply_fail_num']} empty={r['empty_num']} p2p_fail={len(r['only_p2p_fail'])} f2p_fail={len(r['only_f2p_fail'])} both_fail={len(r['both_fail'])}")
except Exception:
    print("report_missing")
PY
)
  log "EVAL $name rc=$rc wall_s=$(( $(date +%s)-S )) $summary"
}

rmi_chunk_images() { # stdin: images to remove
  local n=0 img
  while read -r img; do
    [ -n "$img" ] || continue
    docker rmi "$img" >/dev/null 2>&1 && n=$((n+1))
  done
  docker image prune -f >/dev/null 2>&1
  log "CLEAN rmi=$n dangling_pruned vm_used=$(vm_used)B"
}

chunk_json() { # stdin: instance ids -> $1 output json path
  python3 -c 'import json,sys; json.dump([l.strip() for l in sys.stdin if l.strip()], open(sys.argv[1],"w"))' "$1"
}

# ---- Phase 1: evaluate images already present, then remove them ----
PRESENT_IMAGES=$(docker images --format '{{.Repository}}:{{.Tag}}' | grep '^backportbench/' | sort)
if [ -n "$PRESENT_IMAGES" ]; then
  # map present images -> instance ids
  PRESENT_IDS=$(while read -r img; do grep -P "\t$(printf '%s' "$img" | sed 's/[.[\*^$]/\\&/g')$" "$WORK/manifest.tsv" | cut -f1; done <<< "$PRESENT_IMAGES")
  if [ -n "$PRESENT_IDS" ]; then
    N=$(printf '%s\n' "$PRESENT_IDS" | wc -l)
    printf '%s\n' "$PRESENT_IDS" | chunk_json "$WORK/chunk-present.json"
    log "phase1: evaluate $N pre-present images"
    run_chunk p0-present "$WORK/chunk-present.json"
    printf '%s\n' "$PRESENT_IDS" >> "$WORK/done.txt"
    printf '%s\n' "$PRESENT_IMAGES" | rmi_chunk_images
  fi
fi

# ---- Phase 2: bounded pull -> eval -> rmi loop over the rest ----
CHUNK=0
while :; do
  REMAIN=$(python3 - "$WORK/manifest.tsv" "$WORK/done.txt" <<'PY'
import sys
done=set(open(sys.argv[2]).read().split())
for l in open(sys.argv[1]):
    iid=l.split('\t')[0]
    if iid not in done: print(l.rstrip())
PY
)
  [ -z "$REMAIN" ] && break
  CHUNK=$((CHUNK+1))
  : > "$WORK/chunk-$CHUNK.ids"
  : > "$WORK/chunk-$CHUNK.images"
  while read -r line; do
    [ "$(wc -l < "$WORK/chunk-$CHUNK.ids")" -ge "$CHUNK_MAX" ] && break
    iid="${line%%$'\t'*}"; img="${line#*$'\t'}"
    docker images --format '{{.Repository}}:{{.Tag}}' | grep -Fxq "$img" && { echo "$iid" >> "$WORK/chunk-$CHUNK.ids"; echo "$img" >> "$WORK/chunk-$CHUNK.images"; continue; }
    used=$(vm_used)
    if [ -n "$used" ] && [ "$used" -gt "$VM_GUARD_BYTES" ]; then
      log "GUARD: vm_used=$used >= $VM_GUARD_BYTES, stopping pulls for this chunk"
      break
    fi
    S=$(date +%s)
    if timeout 600 docker pull -q "$img" >/dev/null 2>&1; then
      log "PULL_OK $img $(( $(date +%s)-S ))s"
      echo "$iid" >> "$WORK/chunk-$CHUNK.ids"
      echo "$img" >> "$WORK/chunk-$CHUNK.images"
    else
      log "PULL_FAIL $img $(( $(date +%s)-S ))s"
    fi
  done <<< "$REMAIN"
  [ -s "$WORK/chunk-$CHUNK.ids" ] || { log "no images pulled in chunk $CHUNK, stopping"; break; }
  chunk_json "$WORK/chunk-$CHUNK.json" < "$WORK/chunk-$CHUNK.ids"
  run_chunk "p$CHUNK" "$WORK/chunk-$CHUNK.json"
  cat "$WORK/chunk-$CHUNK.ids" >> "$WORK/done.txt"
  rmi_chunk_images < "$WORK/chunk-$CHUNK.images"
done

# ---- Final: sweep any leftover instance images, aggregate ----
docker images --format '{{.Repository}}:{{.Tag}}' | grep '^backportbench/' | rmi_chunk_images
docker container prune -f >/dev/null 2>&1
docker builder prune --keep-storage 5GB -f >/dev/null 2>&1

python3 - "$WORK" <<'PY'
import json, glob, os, sys, datetime
work=sys.argv[1]
reports=sorted(glob.glob(f"{work}/reports/*.json"))
success=set(); id_fails={"p2p_fail":set(),"f2p_fail":set(),"both_fail":set()}
count_fails={"apply_fail":0,"empty":0}
chunks={}
for rp in reports:
    r=json.load(open(rp)); name=os.path.basename(rp)[:-5]
    chunks[name]={k:(len(r[k]) if isinstance(r[k],list) else r[k])
                  for k in ("backport_success","only_p2p_fail","only_f2p_fail","both_fail","empty_num","apply_fail_num")}
    success.update(r["backport_success"])
    id_fails["p2p_fail"].update(r["only_p2p_fail"])
    id_fails["f2p_fail"].update(r["only_f2p_fail"])
    id_fails["both_fail"].update(r["both_fail"])
    count_fails["apply_fail"]+=r["apply_fail_num"]; count_fails["empty"]+=r["empty_num"]
allids=[l.split("\t")[0] for l in open(f"{work}/manifest.tsv")]
unaccounted=[i for i in allids if i not in success and not any(i in s for s in id_fails.values())]
log_lines=open(f"{work}/logs/full-run.log").read().splitlines()
pull_ok=sum(1 for l in log_lines if "PULL_OK" in l)
pull_s=sum(int(l.split()[-1][:-1]) for l in log_lines if "PULL_OK" in l and l.split()[-1].endswith("s"))
out={"date":datetime.datetime.utcnow().isoformat()+"Z","benchmark":"BackportBench groundtruth","workers":16,
     "instances_total":len(allids),"success":len(success),"success_list":sorted(success),
     "id_failures":{k:sorted(v) for k,v in id_fails.items()},
     "count_failures":count_fails,"unaccounted":unaccounted,
     "chunks":chunks,"pulls_ok":pull_ok,"pull_time_total_s":pull_s,
     "pinned_commit":"a7bb4ed"}
json.dump(out,open("matrices/backportbench-full-results.json","w"),indent=1)
print(f"AGG success={len(success)}/{len(allids)} unaccounted={len(unaccounted)} apply_fail={count_fails['apply_fail']} empty={count_fails['empty']} pulls_ok={pull_ok} pull_s={pull_s}")
PY
log "FULL_RUN_DONE $(docker system df | tr '\n' '|')"
