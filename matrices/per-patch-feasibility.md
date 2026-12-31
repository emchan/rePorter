# Per-patch feasibility (directive 6)

Gate: **viable** iff (1) clean applicability AND (2) AI-adaptability (applies + passes target tests) AND (3) test-case backportability all yes; else **conditional** with blocking reason. Measured 2026-12-30 on samples actually exercised; full-dataset PortGPT runs require LLM API + Docker (unavailable here, see `tests/results.log`).

## Sample A — patch-dataset libtiff (real `git apply --check` against `target_release`)

Target source fetched shallow at each case's `target_release` from its `project_url`; `real.patch` checked with plain and `--3way` apply. Build execution note (both cases): ASan-instrumented configure conftests hang nondeterministically (~17% of runs, ASLR-dependent ASan init hang in the Docker Desktop VM kernel; also loops on bind mounts). Validated workaround: run the case in a **privileged** container on **container-internal storage** under `setarch x86_64 -R` (30/30 conftest runs pass vs 25/30 without). `detect_leaks=0` does *not* fix it. Timings above are with this workaround.

| Case | (1) Clean applicability | (2) AI-adaptability | (3) Test-case backportability | Verdict |
|---|---|---|---|---|
| libtiff/CVE-2023-3576 (`tools/tiffcrop.c`) | **yes** — `git apply --check` clean at `13f294c…` (0.003s), `--3way` 0.008s; download+checkout 7.6s | not measured via agent (no LLM key in env; GT patch needs no adaptation) | **yes** — case `build.sh`/`test.sh`/`poc.sh` executed in-container (see build note): compile 10s, `make check` 15s (88 PASS, 1 FAIL `testdeflatelaststripextradata.sh` — **also fails unpatched control**, pre-existing), PoC 0s rc=0 with 0 sanitizer hits vs control rc=1 LeakSanitizer | **viable** for GT patch (agent-adaptation term unmeasured, needs API key) |
| libtiff/CVE-2023-40745 (`tools/tiffcp.c`) | **yes** — clean at `62169a2…` (`--check` 0.002s, 3-way 0.003s); download+checkout 4.8s | not measured via agent (same) | **yes** — compile 10s, `make check` 14s (88 PASS, same 1 pre-existing FAIL), PoC: patched = graceful error rc=1, 0 ASan hits vs control ASan SEGV | **viable** for GT patch (agent term unmeasured) |

Failure-mode taxonomy to record when (1)=no (directive 6): context drift / missing API / renamed symbols / dependency propagation — none observed in Sample A (both clean).

## Sample B — BackportBench example patches (`eval/example_patches/`: django_220, django_232, socket.io-parser_71)

| Case | (1) | (2) | (3) | Verdict |
|---|---|---|---|---|
| socket.io-parser_71 (+_72/_145/_146, qs_94–97) | **yes** (groundtruth mode: harness `git apply /check/gold_patch.diff` inside instance image; 8/8 applied) | n/a — gold patches, no agent run (no LLM key) | **yes** — evaluator ran before/after test suites in each instance image; 8/8 backport_success, 0 apply-fail/empty at workers 1/2/4/8 (wall 109/55/29/15s) | **viable** for GT patches |
| **Full BackportBench (all 202, 2026-12-31)** | **yes** — 0 apply-fail across all 202 (gold patches apply in every instance image) | n/a (groundtruth mode) | **yes** — before/after test suites ran in all 202 instances: **198/202 backport_success**; failures: django_211/294/380 (p2p), django_620 (f2p) — gold-patch/instance properties, identical at every worker count | **viable for 198; 4 conditional** (gold patch fails its own instance oracle — see `matrices/backportbench-full.md`) |

## How to extend (once Docker + API keys exist)

For each patch-dataset case: fetch target at `target_release` → `git apply --check` / `--3way` → attempt PortGPT (`github/portgpt/src/backporting.py --config <case>/config.yml`) → run case `build.sh`/`test.sh`/`poc.sh` in `tests/container/patch-dataset` → record (1)(2)(3) + failure mode here. For BackportBench: pull instance image, run `backport_run_evaluation.py`, record per-ecosystem parsers' verdicts.
