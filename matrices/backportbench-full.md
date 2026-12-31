# BackportBench full run — groundtruth mode (202/202 instances)

Run: 2026-12-31, `tests/bench/backportbench_full.sh`, evaluator pinned `a7bb4ed`, `--mode groundtruth --workers 16` (directive 11: one thread per logical core), chunked pull→eval→rmi with 120 GB VM guard (directive 12).

## Result

| Metric | Value |
|---|---|
| Instances evaluated | **202 / 202** (9 chunks: p0-present + p1…p8, all rc=0) |
| Ground-truth backport success | **198 (98.0%)** |
| Failures (gold patch does not fully validate) | 4: `p2p_fail` django_211, django_294, django_380; `f2p_fail` django_620; `both_fail` 0; `apply_fail` 0; `empty` 0; unaccounted 0 |
| Eval wall time (sum of chunks) | 3,011 s (~50 min total across 9 chunks at workers=16) |
| Image pulls | 148 pulled this run (54 pre-present), total pull time **10,373 s (~2.9 h)** — network-bound |
| Chunk eval walls | p0 66s · p1 327s · p2 216s · p3 613s · p4 815s · p5 256s · p6 171s · p7 418s · p8 129s |

## Space accounting (directive 12)

| Checkpoint | Images | VM usage |
|---|---|---|
| Before run | 73 (139.5 GB incl. 54 instance images) | ~146 GB |
| After every chunk (`CLEAN rmi=20`) | — | **41 GB** (guard 120 GB never hit) |
| After final sweep | 19 (only `reporter/*` + pinned bases + pre-existing user image), **0 backportbench images**, 0 containers | 24.98 GB |

Per-chunk pull/eval timings: `matrices/backportbench-full-results.json` (chunks, pull counts, success lists).

## Interpretation

- Ground-truth validation passes for 98% of instances: the harness (before/after test suites inside each instance image) confirms gold patches resolve their F2P/P2P sets. The 4 failures are **django-only** and are properties of the gold patches/instance definitions (they fail identically regardless of worker count — subset runs earlier showed identical results at workers 1/2/4/8/16), not of backporting or of this machine.
- Throughput is **network-bound** (2.9 h pulls vs 0.8 h eval): dense cores are already fully used at workers=16 (16-instance HT sweep: 33s@8 vs 19s@16, 1.74×). For full runs, network/storage bandwidth — not CPU — is the binding constraint (consistent with `matrices/phase-x-hardware.md` spend order #4).
