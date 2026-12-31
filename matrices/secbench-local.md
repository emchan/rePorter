# SEC-bench with local LLM (qwythos-9b-v2 on nimo) — benchmark 3 of the ordered list

Runs 2026-12-31, `tests/bench/secbench_run.sh` + `tests/bench/secbench-nimo.toml`, harness image `reporter/sec-bench:31eb434` (editable SEC-bench/smolagents fork), instance images `hwiwonlee/secb.eval.x86_64.*:patch` (public), LLM = `openai/qwythos-9b-v2` @ `http://100.74.63.6:1234/v1` (nimo, OpenCode `lmstudio-nimo` provider), task=`patch`, `max_steps=30`, `timeout_seconds=3000`.

## Results (medium mode: patch applied + compiles + PoC run with dataset-expected exit)

| Run | Instances | workers | Result | Notes |
|---|---|---|---|---|
| Pilot (oss+eval mix) | 2 | 16→ | **1/2** | `wasm3.ossfuzz-42496369` **success=true** (578B null-deref fix in `m3_compile.c`: apply ✓, ASan compile ✓, PoC → handled `Error: unknown opcode`); `njs.cve-2022-32414` no submission in 30 steps |
| Contention run | 16 (eval split) | 16 | 0/16 | avg **156s/step** (max 263s) → 13× `Agent run exceeded timeout of 1800 seconds` (409s were shutdown races); 3 completed without submitting |
| Retuned run | 8 (one per project: njs, gpac, mruby, libredwg, libarchive, faad2, exiv2, imagemagick) | 4 | **0/8** | no timeouts; **221 steps, avg 58.6s/step**; all agents ran full 30-step budget with real work (input context 627K–740K tokens, 3–15K output/step) but never reached the submit tool |

Cumulative: **1/11 instances solved** (all from the pilot); eval-split CVE patching tasks: 0/8 at 30 steps.

## What this measures (and does not)

- Pipeline health: pre-flight → agent-in-instance-container → nimo LLM → patch → eval (apply/compile/PoC) → report → image sweep, all containerized (directives 3/10/11/12) — verified working.
- The 0/8 is a **model-capability/budget result for qwythos-9b-v2 at 30 steps**, not a pipeline failure: step times were contention-free (27–63s), zero timeouts, agents demonstrably exploring (context growth above).
- Conditions attached to every number: local 9B model, 30 steps, `patch` task, workers=4, pinned harness `31eb434`, date 2026-12-31. Not comparable to SEC-bench leaderboard runs (GPT-class models, per evidence conventions).

## Contention finding (feeds README Key findings #3)

| workers | avg step | outcome |
|---|---|---|
| 2 (pilot) | ~50s | wasm3 solved |
| 4 (retuned) | 58.6s | completed, no timeouts |
| 16 | 156s (max 263s) | all missed 1800s cap |

Shared-LLM throughput scales down with fan-out; worker count must keep the endpoint unsaturated.

## Space accounting (directive 12)

Each run's `hwiwonlee/*` images removed by the wrapper (including on failure): VM after final run = **19 images / 25.53 GB / 0 containers** (same as before the benchmark). Session outputs kept as evidence: `/tmp/opencode/secbench-out/` (~700 KB total).

## Known fixes this benchmark required (committed `887e5f9` and follow-ups)

1. litellm needs `openai/` provider prefix even with `api_base` (else `LLM Provider NOT provided`).
2. pip ≥26 rejects `git+…#egg=smolagents[…]` inside instance containers → editable fork install at `/opt/smolagents` takes upstream's `install_local_smolagents` path.
3. eval's container-local `tempfile` dir invisible to dockerd → `TMPDIR` same-path host bind.
4. `qwen/qwen4-35b-a3b` on nimo: `state:"loaded"` but unresponsive (5 probes, http=000) — switched to qwythos per user.
