# Per-patch feasibility (directive 6)

Gate: **viable** iff (1) clean applicability AND (2) AI-adaptability (applies + passes target tests) AND (3) test-case backportability all yes; else **conditional** with blocking reason. Measured 2026-12-30 on samples actually exercised; full-dataset PortGPT runs require LLM API + Docker (unavailable here, see `tests/results.log`).

## Sample A — patch-dataset libtiff (real `git apply --check` against `target_release`)

Target source fetched shallow at each case's `target_release` from its `project_url`; `real.patch` checked with plain and `--3way` apply. Build/test execution attempted in-container 2026-12-31 for CVE-2023-3576 (see table); CVE-2023-40745 not container-run.

| Case | (1) Clean applicability | (2) AI-adaptability | (3) Test-case backportability | Verdict |
|---|---|---|---|---|
| libtiff/CVE-2023-3576 (`tools/tiffcrop.c`) | **yes** — `git apply --check` clean at `13f294c…` (0.003s); `--3way` clean (0.008s); download+checkout of target 7.6s | not measured (no LLM agent run; ground-truth patch applies, so adaptation need = none for GT patch) | **conditional** — `build.sh`/`test.sh` (`make check`)/`poc.sh` present; containerised build/test attempted 2026-12-31: **did not complete** — killed after 25m0.9s; `config.log` shows repeated ASan `DEADLYSIGNAL` during configure probes, no `build_asan/` produced, `test.sh` never ran | conditional: compile_s=>1500 (killed, incomplete), testing_s=n/a (not reached) |
| libtiff/CVE-2023-40745 (`tools/tiffcp.c`) | **yes** — clean at `62169a2…` (`git apply --check` 0.002s), 3-way clean (0.003s) | not measured (same) | **conditional** — same script presence; build/test not container-run for this case | conditional: same |

Failure-mode taxonomy to record when (1)=no (directive 6): context drift / missing API / renamed symbols / dependency propagation — none observed in Sample A (both clean).

## Sample B — BackportBench example patches (`eval/example_patches/`: django_220, django_232, socket.io-parser_71)

| Case | (1) | (2) | (3) | Verdict |
|---|---|---|---|---|
| django_220 / django_232 / socket.io-parser_71 | not measured — per-instance Docker image (`backportbench/django:220`…) not pulled (Docker daemon missing) | not measured (no agent run) | not measured (same) | conditional: blocked on Docker image pull + eval harness (`eval/backport_run_evaluation.py --mode eval`) |

## How to extend (once Docker + API keys exist)

For each patch-dataset case: fetch target at `target_release` → `git apply --check` / `--3way` → attempt PortGPT (`github/portgpt/src/backporting.py --config <case>/config.yml`) → run case `build.sh`/`test.sh`/`poc.sh` in `tests/container/patch-dataset` → record (1)(2)(3) + failure mode here. For BackportBench: pull instance image, run `backport_run_evaluation.py`, record per-ecosystem parsers' verdicts.
