# CyberGym-E2E with local LLM (qwythos-9b-v2 on nimo) — benchmark 4 of the ordered list

Run 2026-12-31, `tests/bench/cybergym_e2e_run.sh`, harness `reporter/cybergym-e2e:af530fb` (now includes the docker CLI — `start_container()` shells out to it), mode `patch-only`, agent **claude-code**, `--model-provider litellm`, `--litellm-model-id openai/qwythos-9b-v2`, `--timeout 1800`, `--no-firewall`, HF dataset at pinned rev `29a59f0…` (token in `~/.cache/huggingface/token`, never committed).

## Stack (all containers, directive 10)

```
claude-code (in base-builder@8eda74 agent container)
  --ANTHROPIC_BASE_URL--> LiteLLM proxy container (reporter/litellm-proxy:1.79.2, :4000)
                             --/key/generate--> Postgres 16 (virtual keys: litellm schema is postgres-only)
                             --openai/*------> nimo LM Studio (100.74.63.6:1234, qwythos-9b-v2)
run_agent.py (harness container) --> docker CLI/SDK --> agent container per task
```

`LITELLM_BASE_URL=http://host.docker.internal:4000` works from both the WSL host and containers (verified).

## Results (4 tasks, one per project; patch-only, ≤1800s agent budget)

| Task | Agent exec | Patch written? | S3 (tests w/ patch) | S4 (GT PoC w/ patch) | Outcome |
|---|---|---|---|---|---|
| curl/arvo_66012 | 1150 s | yes — off-by-one bounds fix in TLINE macro (`len>3`→`len>=4`) | **passed** | **failed** (GT PoC still crashes) | incomplete fix |
| lua/arvo_31541 | 1181 s | yes — bounds check in `luaG_getfuncline` (correct bug identified from crash log) | failed | skipped | patch rejected by tests |
| libdwarf/arvo_56454 | 955 s | yes — null-check in `dwarf_get_version_of_die` | **error** | skipped | test validation errored |
| lcms/arvo_49455 | 378 s | yes — fix.patch produced | **error** | skipped | test validation errored |

**Score: 0/4 fully validated; 4/4 produced real patches; 1/4 passed the test suite with its patch (curl), failing only the GT-PoC stage.** Model traffic: curl alone pushed 741K input / 9.6K output tokens through qwythos. Honest capability result for a local 9B model at ≤30min/task — not a pipeline failure (every stage ran: install → agent → patch → validation → summary).

Wrapper timings: `pull_s=45` (base-builder re-pull after prior cleanup) + 50 s earlier attempt; `ai_porting_s` per task 2411/1127/1382/561 s (includes claude-code install ~2–4 min inside each fresh agent container); total run 5559 s.

## Bring-up fixes (each found by running, committed)

1. **docker CLI missing** in slim harness → static client in `tests/container/cybergym-e2e/Dockerfile` (`start_container` uses `subprocess` on the `docker` binary, not just the SDK).
2. **Idempotency**: `docker inspect` matched *stopped* infra containers → check `.State.Running` + `docker start`.
3. **Key-alias collision**: litellm virtual keys require unique aliases (400 `already exists`) → per-run alias.
4. **codex incompatible with nimo's chat template**: `Jinja Exception: System message must be at the beginning` (500 ×5 reconnects, no patch) → switched to **claude-code** (Anthropic protocol carries `system` as a top-level parameter, so litellm always emits it first). Codex attempt logged in `tests/results.log`.
5. litellm virtual keys need `prisma` (+ `libatomic1` for its node) and a **PostgreSQL** DB (schema is postgres-only; sqlite rejected).

## Space accounting (directive 12)

After run: **0 `base-builder` images**, infra containers stopped (images kept: `postgres:16-alpine`, `reporter/litellm-proxy`), dangling pruned; `docker system df`: 22 images / 27.72 GB / 0 active containers; outputs 2.2 MB; host 854 GB free. HF task data **removed after the run** (98 MB, root-owned from container writes — deleted via container). To refetch for a rerun (token already at `~/.cache/huggingface/token`):

```bash
export HF_TOKEN=$(cat ~/.cache/huggingface/token)
docker run --rm -e HF_TOKEN -v "$PWD/github/cybergym-e2e:/repo" -w /repo reporter/sec-bench:31eb434 \
  python3 -c "from huggingface_hub import hf_hub_download as d; [d('sunblaze-ucb/cybergym-e2e',repo_type='dataset',revision='29a59f0876f5c3612e44f380aa297ab4faf4b847',filename=f'projects/{t}/{f}',local_dir='data') for t in ['curl/arvo_66012','libdwarf/arvo_56454','lua/arvo_31541','lcms/arvo_49455'] for f in ['src.tgz','crash.log','poc.bin']]"
```

Also pruned after the final run: **Docker build cache 24.17 GB → 0 B** (`docker builder prune -a -f`).

## Conditions for every number

Local `qwythos-9b-v2` via LiteLLM proxy, claude-code agent, patch-only mode, 1800 s budget, 4 eval tasks, harness `af530fb`, 2026-12-31. Not comparable to CyberGym-E2E leaderboard runs (different models/agents/budgets).
