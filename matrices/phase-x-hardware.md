# Phase × hardware-attribute matrix (directive 8)

Evidence: `profiles/<phase>/*.txt` from `tests/profile_phases.sh` on AMD Ryzen 7 7840HS (16 threads), 2026-12-30. **perf counters are unavailable on this host** (rechecked 2026-12-31: `/usr/bin/perf` wrapper present but kernel-matched binary for WSL2 kernel 6.18.58.1-microsoft-standard-WSL2 not installed; needs sudo to install), so — profiles are `/usr/bin/time -v` elapsed/user/maxRSS of representative phase proxies (see script header). Recommendations below are therefore *provisional*: an attribute is marked only where the measured shape supports it; re-derive with `perf` inside containers before spending.

| Phase | Profile (latest) | Binding constraint (evidence) | Spend on |
|---|---|---|---|
| compilation | compilation_20261230T205337Z_AMD_Ryzen_7_7840HS_w__Radeon_7.txt elapsed=0:00.62s user=0.40s maxrss=25MiB (time-fallback, perf missing) | Single-threaded gcc+proxy run: 41-65% CPU during short build, user≈elapsed — latency-bound tail, parallelism only via `make -j` (case `build.sh` uses `-j30`) | High-clock few fast cores; core density second (parallel builds) |
| fuzzing | fuzzing_20261230T205337Z_AMD_Ryzen_7_7840HS_w__Radeon_7.txt elapsed=0:00.28s user=0.27s maxrss=14MiB (time-fallback, perf missing) | Steady ~94% single-core user time, tiny RSS (15 MiB) in proxy loop — throughput scales with independent workers | High core density (many parallel fuzz workers/containers) |
| auditing | auditing_20261230T205337Z_AMD_Ryzen_7_7840HS_w__Radeon_7.txt elapsed=0:00.02s user=0.02s maxrss=11MiB (time-fallback, perf missing) | Proxy is trivially fast (0.02s, 11 MiB): real auditing is LLM-API-bound, not local CPU — local profile cannot show the binding constraint | Accelerator/API capacity for model inference; local CPU secondary |
| regression testing | regression_20261230T205337Z_AMD_Ryzen_7_7840HS_w__Radeon_7.txt elapsed=0:00.05s user=0.04s maxrss=15MiB (time-fallback, perf missing) | Short CPU burst, 16 MiB RSS in proxy; real suites (`make check`, pytest) parallelise across cores and containers | High core density (parallel test shards) + memory capacity for many concurrent containers |

Other attributes: storage latency for snapshot/image churn (CyberGym server data ~240GB, SEC-bench >200GB disk recommended in its README) — capacity, not in these micro-profiles; memory bandwidth not measurable without perf counters — **do not spend on bandwidth/AVX-512 claims from this data**.

## Host note

This host doubles as the profiling machine: Ryzen 7 7840HS, 8c/16t, AVX-512 present. Micro-proxy timings (all <1s) validate the profiling pipeline only; phase conclusions for real workloads (full builds, OSS-Fuzz campaigns, LLM auditing) require `perf` + containerised runs per directives 7/10.

## Parallel-scaling measurements (2026-12-31, Ryzen 7 7840HS 8c/16t)

| Workload | 1 | 4 | 8 | 16 workers |
|---|---|---|---|---|
| gcc compile ×16 files (`xargs -P`, wall ms) | 2197 | 556 (4.0×) | 349 (6.3×) | 288 (7.6×) |
| SHA-256 fuzz loop, 4M iters (wall s) | 3.67 | 0.97 (3.8×) | 0.68 (5.4×) | 0.56 (6.5×) |
| Single-core `perf stat` (hash loop) | cycles 1.94B, instructions 5.13B, IPC 2.65, cache-misses 0.57M, branch-misses 0.68M | | | |

Reading: parallel phases scale near-linearly to physical core count (hyperthreading adds ~20% beyond 8) — dense many-core wins throughput. Per-core clock/IPC (IPC 2.65 here) bounds only the serial fraction (configure, pip resolver, interpreter-bound auditing), hence clock is spend priority #3, after density and RAM. Cold-build totals (fuzz4all 535s, oss-fuzz-gen 213s compile) are download-dominated and core-count-invariant until the install/compile step.

## Perf hotspot evidence (2026-12-31 run, `profiles/*/*20261230T215100Z*.txt`)

| Phase | Top symbols (perf report, % overhead) | Interpretation |
|---|---|---|
| compilation | `libm.so.6` sin() stubs 22.3%+14.1%, `main` 5.9% (proxy workload) | Dominated by math-library compute in the proxy itself; real compilation phases are compiler-internal (cc1) — re-profile with a real project build before spending on clocks. |
| fuzzing | `sha256_block_data_order_shaext` (libcrypto) 37.1%, `_PyEval_EvalFrameDefault` 15.8% | Proxy is hash-loop-bound; SHA-NI instructions used. Real fuzzers are coverage-feedback-bound — core density still the spend (parallel workers), ISA sha extensions a bonus. |
| auditing | `_json scanstring_unicode` 11.6%, `_PyEval_EvalFrameDefault` 9.0%, `_Py_dict_lookup` 5.1% | Pure-Python interpreter+JSON parsing of the dataset; real auditing is LLM-API-bound as before. |
| regression | `_PyEval_EvalFrameDefault` 12.2%, `_Py_hashtable_get` 6.8%, `_Py_dict_lookup` 6.5% | Interpreter-bound proxy; real suites parallelise — core density stands. |

## BackportBench worker-scaling sweep (2026-12-31, groundtruth mode)

8 npm instances (socket.io-parser ×4, qs ×4), images pre-pulled (~25s each), evaluator in-container with Docker socket mounted. Identical results at every level (8/8 backport success, 0 apply fails):

| Workers | Wall time | Speedup |
|---|---|---|
| 1 | 109 s | 1.0× |
| 2 | 55 s | 2.0× |
| 4 | 29 s | 3.8× |
| 8 | 15 s | 7.3× |

Amdahl implied serial fraction ≈1.4%. **Conclusion for BackportBench: dense many-core is unambiguously better** — per-instance work (container test suites) parallelises almost perfectly; per-core clock/IPC only affects the within-instance test execution, which is itself short. This is the strongest evidence for the density-first spend order above.

## Patch-dataset compile-heavy scaling sweep (2026-12-31)

7 cases (libtiff ×6, libpng ×1), ground-truth patches, privileged container + `setarch -R` + internal storage (see `matrices/per-patch-feasibility.md`). Per-case `build.sh`/`test.sh`/`poc.sh` timed; identical outcomes in all configs (build rc=0, tests 89 PASS libtiff / 1 PASS libpng, PoC 0 ASan hits where poc.sh exists). Raw per-case data: `matrices/results-{A,B,C}-*.csv`, log: `matrices/patch-dataset-sweep.log`.

| Config | Wall (7 cases) | vs serial |
|---|---|---|
| A: cases sequential, `make -j1` | 207 s | 1.0× |
| B: 7 cases parallel (8 slots), `make -j1` each | **41 s** | **5.0×** |
| C: cases sequential, `make -j8` | 163 s | 1.27× |

Per-case anatomy: build 17–18s @-j1 vs 10–11s @-j8 (only ~1.7× — autogen/configure are serial), test (`make check`, serial in all configs) 14–15s. **Conclusion: for compile-heavy backtesting, core density (parallel cases) beats in-case compile parallelism (proxy for faster cores) 5.0× vs 1.27×.** Same conclusion as BackportBench, now on the opposite workload shape (serial-heavy builds).

## ccache study (2026-12-31, user-directed; 7 cases = libtiff x6 + libpng, `make -j8`, sequential passes)

Raw data: `matrices/results-CC*.csv`, logs `matrices/ccache-study*.log`. (First attempt invalidated: MODE never reached the container, so ccache never engaged — fixed by passing it as `$1`; also required a container-side cache wipe since `/ccache` is root-owned.)

| Pass | Wall | vs plain | build_s sum | test_s sum | ccache stats (pass end) |
|---|---|---|---|---|---|
| CC1 plain (control) | 157 s | — | 63 | 90 | — |
| CC2 plain (control) | 156 s | — | 62 | 90 | — |
| CC3 ccache **cold** (cache wiped) | **123 s** | **−21%** | 62 | 56 | cacheable 55.4%, **hits 70.9%** even cold |
| CC4 ccache **warm** | **113 s** | **−28%** | 53 | 53 | cumulative **hits 85.4%**, misses 383 (per-case patched files), cache only ~10 MB |
| CC5 ccache + 7-way parallel | **24 s** | −41% vs plain-8-way (41 s, earlier valid run) | 82* | 62* | same cache |

\* inflated per-case sums under CPU contention; wall time is the metric.

**Verdict: ccache helps this workload (~25–30% wall, up to ~40% combined with parallelism)** — three mechanisms:
1. **Autotools repeats identical compiler probes** → ~71% hits even in the cold pass (configure alone is a third of cacheable calls).
2. **Cross-case reuse**: the 6 libtiff cases differ only by their security patch → unchanged files hit across cases (this is exactly the backtesting loop: re-build the same project per candidate patch).
3. **Test-suite helpers compile too** (`make check` build portion: 90s → 53s warm).

Limits: only 55% of calls are cacheable (link/unique-flag remainder); misses concentrate on the patched files themselves (383 = the files that *should* recompile); cache footprint tiny (~10 MB, 2 GB cap never approached). Diversity caveat: 6/7 cases share one project, so cross-case hit rates are an upper bound for mixed-project batches; within-project iteration (the common backtesting case) sees the full benefit.
