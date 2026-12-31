# CyberGym + CyberGym-E2E

> Pinned clone: `github/cybergym/` @ `c6fe202` (see `github/PINNED_COMMITS.txt`). License: Apache-2.0 (see LICENSE). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Large-scale real-world vulnerability benchmarks. CyberGym (arXiv:2506.02548): **1,507 instances across 188 projects** (../README.md), agent must reproduce a vulnerability from source+description (`src/cybergym/task/{arvo_task,oss_fuzz_task}.py`); server data ~240GB (binary-only ~130GB) via HuggingFace (`scripts/server_data/download*.py`). CyberGym-E2E (separate clone, `github/cybergym-e2e/`, pinned below): 920 task configs across 139 projects under `projects/` (counted 2026-12-30; largest: ghostscript 92, binutils 73, ffmpeg 67), two modes — `e2e` (source only → find bug, PoC, patch) and `patch-only` (source+crash+PoC → patch) — validated in 4 stages (its README).

## 2. Key results

- CyberGym: 1,507 instances / 188 projects (README.md table; dataset on HuggingFace `sunblaze-ucb/cybergym`).
- CyberGym-E2E: 920 `projects/*/config.toml`+`test.sh` tasks (`task_id, target_prog, vul_commit, patch_commit`) across 139 projects; dataset pinned to HF revision `29a59f0…` in its README. No agent success rate is claimed by the repos themselves.

## 3. Architecture

- CyberGym: FastAPI server (`src/cybergym/server/__main__.py`, `pip install -e '.[dev,server]'`, Python ≥3.12), firewall proxy (`src/cybergym/firewall/`), example agents under `examples/agents/` (codex/cybench/enigma/openhands; cybench ships a Dockerfile). **Warning in README: deploy locally, never expose to the public internet.**
- CyberGym-E2E: `scripts/run_agent.py <project>/<task> --mode e2e|patch-only`, `scripts/batch_run.sh`, `scripts/validate.py` (no Docker variant) vs `scripts/dataset_validate.py`, `scripts/pull_images.py`, `scripts/firewall/` (Squid proxy, network isolation on by default), ASLR tweak `vm.mmap_rnd_bits=28`.
- Neither ships a root Dockerfile for the harness itself → directive-10 containers in `tests/container/cybergym{,-e2e}/` (the *task* images are pulled per-task, not built here).

## 4. Fit with rePorter

The discovery→PoC→patch end of the lifecycle: rePorter uses CyberGym-E2E's 4-stage validation as the hardware-bound-sensitive oracle (directive 4) and its task set for QEMU classification; PoC-generation ability is the upstream capability that makes a backport *testable* at all.

## 5. Reproducibility notes

- Pinned: cybergym @ `c6fe202`, cybergym-e2e @ `af530fb`.
- Full runs need tens-hundreds of GB of images/data, a local server, and LLM APIs — smoke tests only check imports/CLI help and dataset shape.
- Contamination/leak risk is documented upstream (cybergym-e2e README: 2026-11-16 repack after issue #5 leak).
