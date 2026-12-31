# rePorter

**Security Patch Backporting Feasibility Reporter**

> **Disclaimer:** This project was AI-generated and may contain mistakes. It is provided for **educational purposes only**. Cloned repositories and projects retain their original licenses; nothing in this repository relicenses third-party work.

rePorter is an analysis tool that evaluates the viability of backporting security patches from upstream projects to downstream distributions and forks. It helps maintainers, security teams, and developers make informed decisions about which vulnerabilities should be prioritized for backporting efforts.

The project studies the emerging *security backporting matrix*: the systems that produce backports, the benchmarks that measure them, and the verification evidence required to trust them on real target stacks.

---

## The problem

Code generation and vulnerability discovery have industrialized (AIxCC-class agents, LLM fuzzing, CyberGym-scale benchmarks), while confirmation, backport validation, and regression testing remain human-bound. A plausible patch is not a verified patch: even the strongest backporting systems leave a residual concentrated in structurally complex and cross-version changes. rePorter exists to make that residual visible and measurable.

---

## Related projects

The following projects define the current state of the art and are the primary subjects of rePorter's analysis.

| Project | Repository | Venue / status | Focus | License |
|---------|-----------|----------------|-------|---------|
| PortGPT | [OS3Lab/patch-backporting](https://github.com/OS3Lab/patch-backporting) + [OS3Lab/patch_dataset](https://github.com/OS3Lab/patch_dataset) | IEEE S&P 2026 | LLM-agent for end-to-end patch backporting; 89.15% on 1,815 cases, 62.33% on 146 complex cases; 9 kernel patches merged | MIT |
| BackportBench | [BackportBench/BackportBench](https://github.com/BackportBench/BackportBench) | arXiv 2512.01396 | Multilingual backport benchmark: 202 tasks from PyPI, Maven, npm with executable Docker environments | MIT |
| VeriPort | paper only ([arXiv:2606.22704](https://arxiv.org/abs/2606.22704)) | arXiv 2026 | Verified backporting via PoC + regression oracles; 95.3% resolve on BackportBench subset; 5,000+ verified patches in production | — |
| CyberGym | [sunblaze-ucb/cybergym](https://github.com/sunblaze-ucb/cybergym) | arXiv 2506.02548 | 1,507 real-world vulnerability reproduction instances across 188 projects (UC Berkeley) | Apache-2.0 |
| CyberGym-E2E | [sunblaze-ucb/cybergym-e2e](https://github.com/sunblaze-ucb/cybergym-e2e) | 2026 | End-to-end evaluation: discovery → PoC → patch | Apache-2.0 |
| SEC-bench | [SEC-bench/SEC-bench](https://github.com/SEC-bench/SEC-bench) | NeurIPS 2025 | Automated benchmarking of LLM agents on real-world software security tasks (UIUC) | MIT |
| Fuzz4All | [fuzz4all/fuzz4all](https://github.com/fuzz4all/fuzz4all) | ICSE 2024 | LLM-as-fuzzer across six input languages; 98 bugs found, 64 previously unknown | CC-BY-4.0 |
| OSS-Fuzz-Gen | [google/oss-fuzz-gen](https://github.com/google/oss-fuzz-gen) | Google | LLM-powered fuzzing harness generation for OSS-Fuzz targets | Apache-2.0 |
| SHERPA | [AIxCyberChallenge/sherpa](https://github.com/AIxCyberChallenge/sherpa) | AIxCC | Security harness engineering framework | MIT |

Two further artifacts are **not** publicly cloneable and are tracked as literature only:

- **VeriPort** — paper-only; no public end-to-end code at time of writing.
- **Porting Benchmark** (ASE 2026, 1,234 cases) — Zenodo record 21785770; artifact access requires permission.

---

## Directives

### 1. Clone the source repositories

All upstream repositories are cloned into the `github/` subfolder, which is gitignored and never committed. Each clone is kept at its upstream default branch; record the pinned commit in the corresponding summary file.

```bash
mkdir -p github
git clone https://github.com/OS3Lab/patch-backporting.git  github/portgpt
git clone https://github.com/OS3Lab/patch_dataset.git       github/patch-dataset
git clone https://github.com/BackportBench/BackportBench.git github/backportbench
git clone https://github.com/sunblaze-ucb/cybergym.git       github/cybergym
git clone https://github.com/sunblaze-ucb/cybergym-e2e.git   github/cybergym-e2e
git clone https://github.com/SEC-bench/SEC-bench.git          github/sec-bench
git clone https://github.com/fuzz4all/fuzz4all.git             github/fuzz4all
git clone https://github.com/google/oss-fuzz-gen.git            github/oss-fuzz-gen
git clone https://github.com/AIxCyberChallenge/sherpa.git       github/sherpa
```

After cloning, refresh every submodule and record provenance:

```bash
for d in github/*/; do
  git -C "$d" submodule update --init --recursive --depth 1 || true
  echo "$d @ $(git -C "$d" rev-parse --short HEAD) ($(git -C "$d" log -1 --format=%cs))"
done | tee github/PINNED_COMMITS.txt
```

### 2. Maintain the summaries

Every cloned project has a detailed markdown summary in `summary/`. Each summary must contain:

1. **Overview** — what the project does and where it sits in the backporting/verification lifecycle.
2. **Key results** — headline numbers with benchmark conditions attached (dataset, model, harness, attempt budget). Never quote a success rate without its substrate.
3. **Architecture** — components, agent/tool design, and how it is executed (CLI, Docker, config).
4. **Fit with rePorter** — what rePorter can borrow, integrate, or benchmark against.
5. **Reproducibility notes** — pinned commit, dependencies, license, and known gaps (e.g., contamination risk for publicly known fixes).

Summary files:

| File | Project |
|------|---------|
| [summary/portgpt.md](summary/portgpt.md) | PortGPT (OS3Lab) |
| [summary/backportbench.md](summary/backportbench.md) | BackportBench |
| [summary/veriport.md](summary/veriport.md) | VeriPort (paper-only) |
| [summary/cybergym.md](summary/cybergym.md) | CyberGym + CyberGym-E2E |
| [summary/sec-bench.md](summary/sec-bench.md) | SEC-bench |
| [summary/fuzz4all.md](summary/fuzz4all.md) | Fuzz4All |
| [summary/oss-fuzz-gen.md](summary/oss-fuzz-gen.md) | OSS-Fuzz-Gen |
| [summary/sherpa.md](summary/sherpa.md) | SHERPA |

### 3. Create a testing script for each project

For every cloned repository, create a testing script at `tests/test_<project>.sh` that answers: *does this project build, and can its evaluation harness run end-to-end on this machine?* Each script must:

- Be self-contained and idempotent: `set -euo pipefail`, no side effects outside its own work directory.
- Verify prerequisites (language runtime, Docker, GPU/accelerator) and fail with a clear message if missing.
- Build or install the project in an isolated environment (venv or container).
- Run the project's smallest available test/evaluation subset (smoke test, not full benchmark).
- Emit a machine-readable result line: `RESULT <project> <pass|fail> <duration_s> <notes>`.
- Record the pinned commit it tested, so results are reproducible.

Template (`tests/_template.sh`):

```bash
#!/usr/bin/env bash
# tests/test_<project>.sh — smoke test for <project>
set -euo pipefail
PROJECT="<project>"
SRC="github/<clone-dir>"
COMMIT="$(git -C "$SRC" rev-parse --short HEAD)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
START=$(date +%s)

# 1. Prerequisites
command -v python3 >/dev/null || { echo "RESULT $PROJECT fail 0 python3 missing"; exit 1; }

# 2. Install (isolated)
python3 -m venv "$WORK/venv"
# shellcheck disable=SC1091
source "$WORK/venv/bin/activate"
pip install -q -r "$SRC/requirements.txt" || pip install -q "$SRC"

# 3. Smoke test: smallest runnable evaluation subset
# (adjust per project: unit tests, dry-run config, or one benchmark instance)
# e.g. pytest "$SRC/tests" -x -q

END=$(date +%s)
echo "RESULT $PROJECT pass $((END-START)) commit=$COMMIT"
```

Run the full suite:

```bash
for t in tests/test_*.sh; do bash "$t" | tee -a tests/results.log; done
```

### 4. Evaluate QEMU-based backtesting feasibility

When the target legacy hardware differs from the host running the tests, evaluate the feasibility of using QEMU with various levels of system CPU flags and feature support to emulate the target and facilitate backtesting:

- Enumerate the CPU feature dimensions that matter for the patch under test: ISA extensions (SSE/AVX2/AVX-512, NEON/SVE, RVV), memory-tagging features, microcode-dependent mitigations, and errata-sensitive behavior.
- For each dimension, define a QEMU `-cpu` configuration (e.g., `qemu64`, `max`, named CPU models with explicit feature masks via `+/-feature` flags) and record whether the emulated configuration is reachable on real hardware of the target generation.
- Classify each benchmark instance as **QEMU-backtestable** (behavior depends only on emulable features) or **hardware-bound** (behavior depends on real silicon, firmware, microcode, or timing that QEMU cannot faithfully reproduce).

** qemu-user cross-architecture emulation.** In addition to system-mode QEMU (which emulates a full machine), evaluate **qemu-user** mode (`qemu-arm`, `qemu-aarch64`, `qemu-riscv64`, etc., via binfmt_misc) to run binaries of other architectures directly on the host. This is the cheapest way to cover ISA-diverse targets without hardware:

- Older x86-64 machines: QEMU system mode with a reduced `-cpu` model (e.g., pre-AVX2 `qemu64` or a named model with `+avx2` disabled) reproduces the feature surface an old machine exposes, including absent vector paths that trigger dispatch bugs.
- Arm and RISC-V: qemu-user runs the target's test binaries natively-emulated, covering NEON/SVE and RVV code paths, different syscall ABIs, and different page-size/memory-model behavior without owning the hardware.
- Record for each architecture: emulator version, `-cpu`/feature flags, guest kernel/libc versions, and whether the run is user-mode (syscall translation) or system-mode (full machine).

**Limitation — functional smoke testing only.** QEMU results are functional smoke tests, not assurance. Some bugs reproduce only on certain hardware and firmware combinations (errata-specific faults, microcode-dependent mitigations, timing/race conditions, cache/coherency behavior). qemu-user in particular does not emulate microarchitecture (cache hierarchy, branch predictors, memory ordering costs), so timing-dependent and performance-sensitive bugs will not reproduce. A QEMU pass does not certify a backport for hardware-bound instances, and a QEMU failure may be an emulation artifact rather than a real regression. Every QEMU-derived result must be labeled with the emulated CPU model and feature set, and hardware-bound instances must be re-validated on real silicon before any feasibility claim is made.

### 5. Build the coverage matrices

Scan all cloned repositories and build two matrices under `matrices/`:

1. **`matrices/repo-x-software.md`** — repo × software tested: for each repo, which target software/projects/benchmarks it evaluates (e.g., CyberGym → 188 OSS-Fuzz projects; BackportBench → PyPI/Maven/npm; OSS-Fuzz-Gen → 297 projects).
2. **`matrices/repo-x-bugtype.md`** — repo × bug type: for each repo, which vulnerability/bug classes it targets or reports (e.g., SHERPA → CWE-122/193/770/415; OSS-Fuzz-Gen → OOB read/write, UAF; SEC-bench → PoC generation + patching).

Derive both matrices from the actual cloned sources (READMEs, config files, benchmark definitions, bug lists) — not from memory. Cite the file or directory each cell is based on, and leave cells empty rather than guessing. Update the matrices whenever a repo is cloned, removed, or bumped to a new pinned commit.

### 6. Per-patch feasibility evaluation

For every candidate patch, evaluate three questions independently and record the answers in the patch's report row:

1. **Clean applicability** — does the patch apply cleanly to each previous/target version? Test with `git apply --check`, three-way apply, and manual adaptation attempts; record the failure mode if it does not (context drift, missing API, renamed symbols, dependency propagation).
2. **AI-adaptability** — can an AI agent adapt the patch so that it applies cleanly *and* passes the target version's test cases? Measure with the backporting agents under test (e.g., PortGPT, generic agent baselines) and record resolve rate per patch complexity class.
3. **Test-case backportability** — can the test cases (PoC oracle, regression suite) themselves be backported cleanly? A patch that applies cleanly is not verified if its tests cannot run on the target version; record whether the test harness compiles and executes against the backported code.

A patch is only marked **viable** when all three answers are yes; partial results (applies cleanly but tests cannot be backported) are recorded as **conditional** with the blocking reason.

### 7. CPU profiling during backtesting

While running the testing scripts and benchmark instances, gather CPU profiles to identify hotspots in each backtesting phase:

- **Compilation** — building the target and the backported patch.
- **Fuzzing** — input generation and execution (Fuzz4All, OSS-Fuzz-Gen, SHERPA harnesses).
- **Auditing** — LLM-driven analysis, patch generation, and crash triage.
- **Regression testing** — running the target's test suite against the backported code.

Use `perf record`/`perf report` (or the platform equivalent) around each phase, capturing at minimum: cycles, instructions, cache misses, branch misses, and context switches. Store profiles under `profiles/<phase>/` with the pinned commit, CPU model, and phase label in the filename so profiles are traceable to a configuration.

### 8. Hardware recommendations from profiles

Based on the collected profiles, suggest for each phase/workload which hardware attribute is the binding constraint and therefore where to spend:

- **High core density** — parallel test execution, fuzzing throughput, microVM hosting.
- **High memory bandwidth / capacity** — proof libraries, corpora, snapshot pools, large-model inference.
- **High-clock (few fast cores)** — compilation tails, elaboration, single-threaded analysis.
- **Other attributes** — accelerator capacity for model inference, IPU/DPU for policy enforcement, storage latency for snapshot churn.

Output the recommendation as a phase × hardware-attribute matrix in `matrices/phase-x-hardware.md`, with the profiling evidence (top hotspots, stall reasons) cited per cell. Recommendations must be derived from measured profiles, not assumed — an attribute is only recommended for a phase if the profiles show that phase is bound by it.

### 9. Master list of all tests and tasks

Maintain `tests/MASTER.md` as the single inventory of every test and task available across all cloned repos. Scan each repository for test entry points and record one row per test/task:

| Column | Content |
|--------|---------|
| Repo | Which cloned repo the test belongs to |
| Test/task | Name or identifier of the test, benchmark, or evaluation task |
| Type | unit test · integration test · benchmark · fuzz campaign · evaluation harness · smoke test |
| Location | Path within the repo (file or directory) |
| Run command | Exact command to execute it |
| Dependencies | Runtime, model API, Docker, GPU/accelerator, network access |
| Last result | pass/fail/skipped with date and pinned commit |
| Notes | Known flakiness, contamination risk, hardware-bound classification (per directive 4) |

Rules:

- Derive the list by scanning the actual cloned sources (`github/*/` — test directories, CI configs, Makefiles, benchmark definitions), not from memory; cite the path each row comes from.
- Cross-link each row to its `tests/test_<project>.sh` wrapper (directive 3) where one exists.
- Mark rows that are hardware-bound (directive 4) so they are not silently skipped when only QEMU is available.
- Regenerate the master list after any clone, removal, or commit bump, and commit the change alongside the matrices.

### 10. Containerize uncontainerized projects

Some cloned projects ship no Dockerfile. Every project must nonetheless be run inside a container: host builds and uncontainerized executions are prohibited. For each uncontainerized project:

- Author `tests/container/<project>/Dockerfile` (pinned base image, project dependencies installed at image-build time) and run it via `docker build`/`docker run`, mounted read-only from `github/<clone-dir>`.
- Record the image tag (including pinned upstream commit) in the project's `tests/test_<project>.sh` wrapper (directive 3); prefer the upstream Dockerfile when one exists.
- A missing Docker daemon is a hard failure with a clear message — never fall back to running on the host.
- Host `venv` setups are not a substitute for the container; keep them only as a documented fallback if Docker is unavailable.

### 11. Hyperthreading A/B evaluation

Determine whether hyperthreading (HT) helps or hurts rePorter's workloads by re-running each test/benchmark at two parallelism levels: **one thread per physical core** vs **one thread per logical core (hyperthread)**. On the current host (8 physical / 16 logical) that is 8 vs 16 workers.

- Apply uniformly: wrapper-level parallelism (`make -j`, BackportBench `--workers`, patch-dataset case concurrency, fuzz/hash loops) — vary *only* the thread/worker count between the two runs; every other condition (same instances/cases, same patches, cached images) stays fixed.
- Report both wall times side by side (and per-phase timings per directive 3) in `matrices/phase-x-hardware.md`, including correctness counts — identical results at both levels are required for the comparison to be valid.
- Interpret per phase: if 16 threads ≈ 8 threads, the phase is bound by something else (serial section, memory/IO, network) and HT siblings add nothing; if 16 threads is *slower*, HT contention hurts and physical-core staffing is the right default; if 16 threads wins materially, HT is worth keeping on.
- Record the host topology (`lscpu`: physical cores, logical cores, HT flag) with every result so the comparison is reproducible on other hardware.

### 12. Clean up old Docker images after each run

Every benchmark run must leave the Docker VM no heavier than it found it (the daemon previously failed around ~150 GB of images on this host):

- **Chunk large image sets:** pull a bounded batch → run the evaluation → `docker rmi` that batch's instance images → `docker image prune` (dangling layers) before pulling the next batch. Bound each batch so peak VM usage stays below the level at which the daemon previously failed; check usage (`df` inside a helper container) before each pull.
- **After a full run:** sweep-remove all instance images for that benchmark (`docker rmi` over `backportbench/*`, `secb.*`, task images…), `docker container prune`, and `docker builder prune --keep-storage 5GB`; record `docker system df` before/after in the run log.
- Keep only pinned base images and `reporter/*` harness images between runs — they are needed for the next run and are small relative to instance datasets.

---

## rePorter usage

### Basic analysis

```bash
npx reporter analyze \
  --target <repo-url> \
  --upstream <upstream-repo> \
  --output report.md
```

### Command-line options

| Flag | Description |
|------|-------------|
| `--target` | The downstream repository to analyze (URL or local path) |
| `--upstream` | Upstream security branch/tag containing the patch |
| `--depth` | How many commits back to search for patches (default: 50) |
| `--min-severity` | Minimum CVE severity to include in report (1-10, default: 7) |
| `--output` | Output file path (default: stdout) |
| `--json` | Output results as JSON instead of markdown |

### Programmatic API

```javascript
const { analyze } = require('reporter');

const result = await analyze({
  target: 'https://github.com/example/dist-project',
  upstream: 'https://github.com/example/upstream-project@v1.2.3',
  depth: 50,
});
```

---

## Hardware guidance

For rePorter's backtesting workload, **dense many-core beats high-frequency few-core**: builds (`make -jN`), per-instance containers, fuzz campaigns, and regression shards are embarrassingly parallel, so throughput scales with core count, while the serial sections (configure/autogen, pip resolver, interpreter-bound auditing) are a small fraction. Spend in this order: 1) core density (32–64 moderate-clock cores), 2) RAM capacity for concurrent containers, 3) per-core clock, 4) network/storage throughput for image pulls — the largest cold-build costs measured here were downloads (fuzz4all 535s, oss-fuzz-gen 213s), not CPU. Detail and profiling evidence: [`matrices/phase-x-hardware.md`](matrices/phase-x-hardware.md) (directive 8).

Measured support (AMD Ryzen 7 7840HS, 8 physical cores / 16 threads, 2026-12-31):

| Workload | 1 worker | 4 workers | 8 workers | 16 workers | Scaling |
|---|---|---|---|---|---|
| Parallel gcc compile (16 C files, `xargs -P`) | 2197 ms | 556 ms (4.0×) | 349 ms (6.3×) | 288 ms (7.6×) | near-linear to physical core count |
| Hash/fuzz loop (4M SHA-256 iterations, `multiprocessing`) | 3.67 s | 0.97 s (3.8×) | 0.68 s (5.4×) | 0.56 s (6.5×) | near-linear to 8 cores, hyperthreads add ~20% |
| Cold container builds (`tests/results.log` history) | fuzz4all compile 535s, oss-fuzz-gen 213s, backportbench 63s, cybergym 55s, cybergym-e2e 29s — dominated by pip/apt downloads, identical on any core count until install/compile, which then parallelises as above | | | | |
| BackportBench groundtruth eval, 8 instances (`--workers`, identical 8/8 success at every level) | 109 s | 55 s (2.0×) | 29 s (3.8×) | 15 s (7.3×) | near-linear to 8 workers; implied serial fraction ≈1.4% (Amdahl) — dense many-core wins for this benchmark |
| patch-dataset compile sweep, 7 cases (libtiff×6+libpng) | serial `make -j1`: 207 s | 8-case parallel `make -j1`: **41 s (5.0×)** | serial `make -j8`: 163 s (1.27×) | in-case compile parallelism gains only ~1.7× (serial configure dominates); parallel cases win — density-first confirmed on compile-heavy workload too (`matrices/results-*.csv`) |
| Single-core ceiling (`perf stat`, hash loop) | 1.94B cycles, 5.13B instructions, IPC 2.65, 0.57M cache-misses — a faster clock/IPC helps only this serial fraction | | | | |

---

## Key findings (measured 2026-12-31)

Evidence: [`matrices/`](matrices/), [`profiles/`](profiles/), `tests/results.log`; per-claim details in the linked files.

1. **Dense many-core beats high-frequency few-core** (see Hardware guidance above): BackportBench 7.3× at 8 workers (serial ≈1.4%); patch-dataset parallel-cases 5.0× vs in-case `make -j8` only 1.27× (serial configure dominates one build); single-core IPC 2.65 — clock only bounds the serial tail. Cold builds are download-bound (fuzz4all 535s, oss-fuzz-gen 213s), so network/storage ranks above clock too.
2. **Hyperthreading helps and never hurt** (Directive 11): 8→16 threads gave gcc +14%, hash-fuzz +27%, BackportBench 1.74× (33→19s), patch-dataset 1.15× — staff to logical cores.
3. **Parallelism has a ceiling set by the shared resource**: SEC-bench at 16 concurrent agents on one LLM endpoint ran 156s/step (vs 27–57s at 4-way) and every agent missed its deadline (0/16). Size worker counts so the shared resource stays unsaturated.
4. **Verification, not patching, is the expensive half**: `git apply --check` takes 0.002–0.008s and ground truth applied everywhere we tested; BackportBench full run validated **198/202 (98%)** gold patches (4 deterministic gold-patch/instance failures, identical at every worker count); libtiff builds ~10s + tests ~15s, PoCs flip from control crash to clean — always run the unpatched control (one test fails with *and* without the patch).
5. **Local LLMs are viable benchmark subjects** with honest labels: qwythos-9b-v2 (nimo) solved `wasm3.ossfuzz-42496369` end-to-end (`success: true`: apply/ASan-compile/PoC-handled) and scored 0/8 on eval-split CVE patching tasks at 30 steps — agents did real work (627–740K-token contexts, 58.6s/step, zero timeouts) but never submitted; model+conditions must accompany every number (`matrices/secbench-local.md`).
6. **Environment landmines, each root-caused**: ASan configure hangs ~17% on WSL2 (fix: privileged + `setarch -R` + internal storage, 30/30); dockerd sees WSL paths but not container-internal ones (fix: `TMPDIR` same-path bind); pip 26 rejects `git+…#egg=` (fix: editable fork install); litellm needs an `openai/` prefix even with `api_base`; no kernel-matched perf exists for WSL2 (fix: userspace generic perf 6.8.1 — all four phases profiled with real counters); QEMU 8.2.2 user-mode verified on x86-64/aarch64/riscv64 incl. RVV; the Docker VM died near ~146GB (fix: chunked pull→eval→rmi with 120GB guard — peak stayed 41–50GB, 139.5GB→24.98GB after BackportBench).
7. **Disk discipline works** (Directive 12): every benchmark run removes its instance images and records `docker system df`; the VM has not approached the failure point since.
8. **ccache is worth ~25–30% on backtesting builds** (measured, `matrices/phase-x-hardware.md`): plain 156–157s → ccache cold 123s (−21%, autotools probe repetition alone gives 71% hits) → warm 113s (−28%, 85% hits), and 24s combined with 7-way parallelism (−41% vs plain parallel) — driven by re-building the same project across candidate patches, the core backtesting loop. Only 55% of compiler calls are cacheable; misses are correctly the patched files.

---

## Tests run (2026-12-30 – 12-31)

All runs are containerized (directives 3/10) with results appended to [`tests/results.log`](tests/results.log); raw artifacts in [`matrices/`](matrices/) and [`profiles/`](profiles/).

### Smoke suite — `tests/test_<project>.sh` ×9, all pass (2026-12-31)

Every wrapper emits `RESULT <project> pass <total_s> download_s=… compile_s=… patch_s=… ai_porting_s=… testing_s=… container_start_s=…`:

| Project | Total | download | compile | testing | container_start | Notes |
|---|---|---|---|---|---|---|
| portgpt | 6s | 0 | 2 | 3 | 0 | upstream Dockerfile; import+py_compile |
| patch-dataset | 3s | 1 | 1 | 1 | 0 | 1,320 configs validated |
| backportbench | 4s | 1 | 2 | 1 | 0 | 202-instance dataset + parsers validated |
| sherpa | 4s | 1 | 1 | 1 | 0 | `batch_generate --help` |
| sec-bench | 6s | 1 | 1 | 2 | 1 | CLI `--help` (evaluator + preprocessor) |
| cybergym | 4s | 2 | 1 | 0 | 1 | package imports |
| cybergym-e2e | 3s | 0 | 1 | 1 | 0 | 920-task inventory validated |
| fuzz4all | 7s | 0 | 1 | 4 | 1 | module imports |
| oss-fuzz-gen | 27s | 1 | 1 | 4 | **21** | start-probe hits its 20s cap (entrypoint wraps `true`) |

Cold first-build `compile_s` (informational): fuzz4all **535s**, oss-fuzz-gen **213s**, backportbench 63s, cybergym 55s, cybergym-e2e 29s (mostly downloads). Machine-readable lines: `tests/results.log`.

### Benchmark runs (the ordered list)

| # | Run | Scope & conditions | Result | Evidence |
|---|---|---|---|---|
| 1 | patch-dataset scaling | 7 cases (libtiff×6+libpng), A: serial `make -j1` / B: 8-way parallel / C: serial `make -j8` | 207s → **41s (5.0×)** parallel-cases vs **163s (1.27×)** parallel-compile | `matrices/results-{A,B,C}-*.csv`, `patch-dataset-sweep.log` |
| 1 | Hyperthreading A/B (directive 11) | same workloads at 8 vs 16 threads; BackportBench 16 instances | gcc 229→197ms (+14%), hash 0.99→0.72s (+27%), BackportBench 33→19s (1.74×), patch-dataset 130→113s (1.15×) — **HT helps** | `matrices/results-HT{8,16}.csv`, `phase-x-hardware.md` |
| — | ccache study (run first, per user) | 5 passes: plain ×2 → ccache cold → warm → ccache+7-way | plain 156/157s → cold **123s (−21%, 71% hits)** → warm **113s (−28%, 85% hits)** → **24s** parallel (−41%) | `matrices/results-CC*.csv`, `phase-x-hardware.md` |
| 2 | BackportBench subset sweep | 8 npm instances, groundtruth, workers 1/2/4/8 | 109/55/29/**15s** (7.3×, serial ≈1.4%), identical 8/8 success | `matrices/phase-x-hardware.md` |
| 2 | **BackportBench full** | all **202 instances**, groundtruth, workers=16, chunked pull→eval→rmi | **198/202 (98%)** success; 4 gold-patch failures (django_211/294/380 p2p, django_620 f2p); pulls 10,373s, eval 3,011s | `matrices/backportbench-full.md`, `backportbench-full-results.json` |
| 3 | SEC-bench pilot | 2 instances, qwythos-9b-v2 @ nimo, 30 steps | **1/2** — wasm3 `success=true` (patch applied, ASan compile, PoC handled); njs no submission | `tests/results.log` |
| 3 | SEC-bench contention run | 16 instances, workers=16 | 0/16 — avg **156s/step** → all hit 1800s cap (409s were shutdown races) | `tests/results.log` |
| 3 | SEC-bench retuned | 8 instances (1/project), workers=4, timeout 3000 | 0/8 — 221 steps @58.6s avg, real work (627–740K-token contexts), no submits within budget; cumulative **1/11** | `matrices/secbench-local.md` |
| 4 | CyberGym-E2E (codex attempt) | patch-only, litellm provider | fail — nimo Jinja `System message must be at the beginning` (codex message order) | `tests/results.log`, trajectory in run log |
| 4 | **CyberGym-E2E (claude-code)** | 4 tasks (curl/libdwarf/lua/lcms), patch-only, ≤1800s/task | **4/4 patches written, 0/4 fully validated** — curl S3 passed/S4 failed; lua S3 failed; libdwarf+lcms S3 error; ai_porting 2411/1127/1382/561s | `matrices/cybergym-e2e-local.md` |

### Infrastructure checks

| Check | Result | Evidence |
|---|---|---|
| QEMU inventory (directive 4) | 8.2.2: system-x86_64 + user aarch64/arm/riscv64 present (system-aarch64 userspace-extracted); functional smokes pass on x86-64, aarch64 (`cortex-a72`, `max`), riscv64 (`rv64,v=true,vlen=128` incl. RVV) | `matrices/qemu-host-inventory.txt`, `qemu-feasibility.md` |
| perf profiling (directive 7) | all 4 phases (compilation/fuzzing/auditing/regression) profiled with real counters via userspace generic perf 6.8.1 (no WSL2 kernel package exists) | `profiles/<phase>/*.txt`, `install_perf_userspace.sh` |
| Per-patch `git apply` (directive 6) | libtiff CVE-2023-3576: `--check` 0.003s, `--3way` 0.008s; CVE-2023-40745: 0.002s/0.003s; both container-built (10s compile, 88 PASS tests, PoCs fixed vs crashing control) — verdicts **viable** for GT patches | `matrices/per-patch-feasibility.md` |
| Container start overhead | 0–1s typical; oss-fuzz-gen 21s (probe cap) | smoke table above, profile headers |

---

## Evidence conventions

rePorter follows the discipline of the source literature it studies: every quantitative claim carries its benchmark conditions — dataset, model, harness, attempt budget, and date. Benchmark results are measurements, not guarantees; success rates from different systems are not comparable unless the substrate is pinned. See the summary files for per-project conditions.

---

## License

MIT License — see [LICENSE](./LICENSE) for details.
