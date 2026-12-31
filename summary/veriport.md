# VeriPort (paper-only)

> Pinned clone: `github/veriport/` @ `— (no clone)` (see `github/PINNED_COMMITS.txt`). License: — (paper only). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Paper-only system (arXiv:2606.22704): verified backporting via PoC + regression oracles, keeping a patch only when both oracles pass on the target version. No public end-to-end code at time of writing (see ../README.md related-projects table) — there is intentionally **no** `github/veriport/` clone and no `tests/test_veriport.sh`.

## 2. Key results

- **95.3% resolve on a BackportBench subset; 5,000+ verified patches in production** (../README.md table, arXiv:2606.22704). Subset selection, model, harness and attempt budget must be taken from the paper — not present in this repo, so treat as literature claims, not reproduced measurements.

## 3. Architecture

- Described (paper): candidate patch → apply to target → PoC oracle (crash pre-patch / no crash post-patch) + regression oracle (target test suite) → accept/reject. This is the same two-oracle pattern rePorter encodes in directive 6 and that SEC-bench/CyberGym-E2E implement inpublic code.

## 4. Fit with rePorter

The verification discipline to copy: a backport is *viable* only when both oracles pass (directive 6's three-question gate). rePorter measures it indirectly by running PortGPT/generic agents under that gate on BackportBench + patch-dataset.

## 5. Reproducibility notes

- Not cloneable; tracked as literature only, like the ASE 2026 Porting Benchmark (Zenodo 21785770, permission-gated). Never fabricate a clone, Dockerfile, or test result for VeriPort.
