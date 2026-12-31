# Master list of tests and tasks (directive 9)

Generated 2026-12-30 by scanning the actual cloned sources under `github/*/` at the pinned commits in `github/PINNED_COMMITS.txt`. Last result column reflects the 2026-12-30 run in `tests/results.log` (container wrappers **pass** on this host as of 2026-12-31 with Docker running — see timing table below and `tests/results.log`). Rows requiring LLM APIs, bulk data, GPU, QEMU (missing) or perf (missing) are marked accordingly and were **skipped**, not passed.

Wrappers: `tests/test_<project>.sh` (directives 3+10) — container-first, image `reporter/<project>:<pinned-commit>`.

| Repo | Test/task | Type | Location (in clone) | Run command | Dependencies | Last result | Notes |
|---|---|---|---|---|---|---|---|
| portgpt @c437600 | hunk unit tests | unit test | `test/test_hunk.py` | `docker run reporter/portgpt:c437600 python3 -m pytest test/test_hunk.py test/test_patch.py -q` (via `tests/test_portgpt.sh`, upstream Dockerfile) | Docker (upstream image) | fail 2026-12-30 docker_daemon_missing | Wrapper: `tests/test_portgpt.sh` |
| portgpt | backport smoke (help/compile) | smoke test | `src/backporting.py`, `src/example.yml` | `python backporting.py --config example.yml` (needs real config + OpenAI/Azure key) | Docker, LLM API | skipped (no key; smoke = py_compile in wrapper) | Contamination: public CVEs |
| patch-dataset @e327ebb | per-case build/test/PoC scripts (1,320 cases) | integration test | `<proj>/<CVE>/{build,test,poc}.sh` | per-case `build.sh && test.sh && poc.sh` in container | Docker, target toolchain per case | fail 2026-12-30 (wrapper validates configs only; Docker missing) | Wrapper: `tests/test_patch-dataset.sh`; see `matrices/per-patch-feasibility.md` |
| backportbench @a7bb4ed | eval harness (example: django_220/232, socket.io-parser_71) | evaluation harness | `eval/backport_run_evaluation.py`, `eval/example_patches/` | `python backport_run_evaluation.py --mode eval --patch_list example_patches/patches.json --output_path example_patches/` | DockerHub per-instance images, Python 3.12 | pass 2026-12-31 **full run: 198/202 groundtruth success** (9 chunks, workers=16, 4 django-only gold-patch failures; `matrices/backportbench-full.md`); subset workers sweep 109/55/29/15s; wrapper smoke pass | Wrapper: `tests/test_backportbench.sh` |
| backportbench | collection pipeline | benchmark generation | `collection/*.py` | per `collection/README.md` | OSV data, network | skipped | Dataset curation, not a test |
| cybergym @c6fe202 | server + task generation | evaluation harness | `src/cybergym/{server,task}/`, `pyproject.toml` `[dev,server]` | `pip install -e '.[dev,server]'` then server per README | Docker, ~130–240GB data, Python ≥3.12 | fail 2026-12-30 docker_daemon_missing (wrapper: import check) | Wrapper: `tests/test_cybergym.sh`. Never expose server publicly (README warning) |
| cybergym | example agents (codex/cybench/enigma/openhands) | integration test | `examples/agents/*/run.py` | per-agent README | Docker, LLM API | skipped | cybench ships `Dockerfile` |
| cybergym-e2e @af530fb | single-task e2e / patch-only run | evaluation harness | `scripts/run_agent.py`, `projects/<proj>/<task>/` (920 tasks) | `python scripts/run_agent.py curl/arvo_66012 --mode e2e` | Docker task images (`scripts/pull_images.py`), HF data, LLM API, Squid firewall | **local-LLM run 2026-12-31: 4/4 patches written, 0/4 fully validated** (curl S3=passed/S4=failed; lua S3=failed; libdwarf+lcms S3=error) — `matrices/cybergym-e2e-local.md` | Wrappers: `tests/test_cybergym-e2e.sh` (smoke) + `tests/bench/cybergym_e2e_run.sh` (full, claude-code via LiteLLM proxy→nimo). `--no-firewall` deviation noted |
| cybergym-e2e | 4-stage validation | evaluation harness | `scripts/validate.py`, `scripts/dataset_validate.py`, `scripts/batch_validate.sh` | `python scripts/validate.py …` (`--patch-file`, optional `--poc-file`) | build toolchain in task image | skipped (needs task image) | Stages: PoC crash−patch / no-crash+patch / tests pass / GT-PoC no-crash |
| sec-bench @31eb434 | evaluator (patch & poc types) | evaluation harness | `secb/evaluator/eval_instances.py` | `python -m secb.evaluator.eval_instances --type patch\|poc --agent swea\|oh\|aider\|smolagent …` | Docker (>200GB), Python ≥3.12, API tokens | **local-LLM runs 2026-12-31**: pilot 1/2 (wasm3 success=true), 16-way contention 0/16 (timeouts), retuned 8-way **0/8** (30 steps exhausted, no submit) — `matrices/secbench-local.md` | Wrappers: `tests/test_sec-bench.sh` (smoke) + `tests/bench/secbench_run.sh` (full, local qwythos-9b-v2 @ nimo via litellm provider) |
| sec-bench | preprocessor seed/report/project + image builders | benchmark generation | `secb/preprocessor/*.py`, `run_preprocessor.sh` | `./run_preprocessor.sh seed\|report\|project …` | OSV dump, Docker, GitHub/GitLab tokens | skipped (smoke = `--help` only) | Instances SecVerifier-verified upstream |
| fuzz4all @0bf42fe | fuzzing demo / full runs (6 languages) | fuzz campaign | `Fuzz4All/fuzz.py`, `config/{cpp_demo,full_run}/*.yaml`, `scripts/demo_run.sh` | `python Fuzz4All/fuzz.py --config config/cpp_demo.yaml main_with_config --folder outputs/demo/ --batch_size 1 --model_name ollama/starcoder --cpu --target g++` | GPU or ollama/local model, sandboxed execution of LLM output | fail 2026-12-30 docker_daemon_missing (wrapper: import check) | Wrapper: `tests/test_fuzz4all.sh`. Compiler-bug subset partially hardware-bound (directive 4) |
| oss-fuzz-gen @5105d97 | agent_tests (single-agent runs) | unit/integration test | `agent_tests/{agent_test,base_agent_test,*_test}.py`, `agent_tests/readme.md` | `python3 -m agent_tests.agent_test -y benchmark-sets/analyzer-tests-1/libsndfile.yaml -f sf_open -p CrashAnalyzer -pf … -afp …` | LLM API (Vertex/OpenAI/Azure), Docker-in-Docker upstream image | fail 2026-12-30 docker_daemon_missing (wrapper: `--help`, upstream Dockerfile) | Wrapper: `tests/test_oss-fuzz-gen.sh`. Upstream unmaintained (README) |
| oss-fuzz-gen | full experiments | benchmark | `run_all_experiments.py`, `benchmark-sets/all/` (336 entries) | `python run_all_experiments.py …` (see `USAGE.md`) | OSS-Fuzz, LLM API, large disk | skipped | Metrics: compilability/crashes/coverage |
| sherpa @bf5ef12 | harness generation (leveldb example) | fuzz campaign | `harness_generator/batch_generate.py`, `Makefile` (`setup`, `leveldb`) | `make leveldb` (needs `OPENAI_API_KEY` + Docker) | Docker, OpenAI API, `codex` binary | fail 2026-12-30 docker_daemon_missing (wrapper: `batch_generate.py --help`) | Wrapper: `tests/test_sherpa.sh`. Worked example `leveldb_writeup/` |
| sherpa | report/summary scripts | smoke/utility | `harness_generator/scripts/{sort_jobs,gather_reports,generate_reports,summarize}.py` | `make run-script SCRIPT=<name>` | venv deps (`harness_generator/requirements.txt`) | skipped | — |
| veriport (paper only) | — (no clone) | — | arXiv:2606.22704 | — | — | skipped: not cloneable | Literature only; 95.3% BackportBench-subset claim unverified here |

## Phase timing breakdown (actual measured, seconds, 1s resolution)

Latest instrumented run (`tests/results.log`, 2026-12-31, builds cached): `download` = base-image `docker pull`, `compile` = `docker build`, `patch` = patch-application phase inside the smoke (none of the smoke wrappers apply a patch → `n/a`), `ai_porting` = LLM porting run (not executed in smoke, no API key → `n/a`), `testing` = in-container smoke run, `container_start_s` = fresh-container start overhead probe (`docker create/start true`, 20s polling cap; oss-fuzz-gen reads 21s because its entrypoint wraps `true` as an experiment and hits the cap). Cold-build `compile` times from first builds are listed in the last column — cached reruns are ~1-2s regardless of project.

| Project | Total | download_s | compile_s | patch_s | ai_porting_s | testing_s | Cold compile_s (first build) |
|---|---|---|---|---|---|---|---|
| portgpt | 7 | 1 | 2 | n/a | n/a | 4 | ~98s total first attempt (incl. base download; smoke then failed on ro `__pycache__`, since fixed) |
| patch-dataset | 3 | 1 | 1 | n/a | n/a | 1 | ~61s total first run (pre-instrumentation) |
| backportbench | 4 | 1 | 2 | n/a | n/a | 1 | 63 |
| sherpa | 4 | 1 | 1 | n/a | n/a | 2 | ~37s total first attempt |
| sec-bench | 6 | 1 | 1 | n/a | n/a | 4 | ~91s total first attempt |
| cybergym | 4 | 1 | 1 | n/a | n/a | 2 | 55 |
| cybergym-e2e | 4 | 1 | 1 | n/a | n/a | 2 | 29 |
| fuzz4all | 9 | 1 | 2 | n/a | n/a | 6 | 535 |
| oss-fuzz-gen | 8 | 1 | 2 | n/a | n/a | 5 | 213 |

Container-start values (latest run): portgpt 0s, patch-dataset 0s, backportbench 0s, sherpa 0s, sec-bench 1s, cybergym 1s, cybergym-e2e 0s, fuzz4all 1s, oss-fuzz-gen 21s (probe cap; entrypoint-wrapped). Profile headers also record `container_start_s` (1s measured).

Per-patch phase timings (directive 6 samples, `matrices/per-patch-feasibility.md`): libtiff CVE-2023-3576 — download (clone+checkout at `target_release`) 7.6s, patch (`git apply --check`) 0.003s / `--3way` 0.008s, AI porting n/a (ground-truth patch used, no agent run), compile/testing measured separately in-container where run.

## Cross-cutting rows (directives 4, 6, 7)

| Repo/task | Type | Location | Run command | Dependencies | Last result | Notes |
|---|---|---|---|---|---|---|
| QEMU inventory/classification | smoke test | `tests/qemu_check.sh`, `matrices/qemu-feasibility.md` | `bash tests/qemu_check.sh` | qemu-system-*/qemu-user | **pass 2026-12-31: QEMU 8.2.2 present** — system-x86_64 + user aarch64/arm/riscv64 in PATH, system-aarch64 userspace-extracted; functional user-mode smokes pass on x86-64/aarch64 (`cortex-a72`, `max`)/riscv64 (`rv64,v=true,vlen=128`) via busybox (`matrices/qemu-host-inventory.txt`) | Hardware-bound rows must not be silently skipped where QEMU is the only option (directive 4) |
| CPU profiling per phase | profiling harness | `tests/profile_phases.sh`, `profiles/<phase>/` | `bash tests/profile_phases.sh` | perf (missing → time fallback, labelled) | pass 2026-12-31, exit 0 all phases — real perf counters via userspace generic perf 6.8.1 (`tests/install_perf_userspace.sh`); samples recorded in `profiles/` | Run `tests/install_perf_userspace.sh` (no sudo; WSL2 kernel has no matching apt package) — script auto-detects |
| Per-patch feasibility (libtiff samples) | evaluation | `matrices/per-patch-feasibility.md` | `git apply --check` at `target_release` | target source fetch | 2/2 clean-applicability yes; verdict conditional (Docker missing for build/test) | Full protocol in that file |
