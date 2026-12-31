# SEC-bench

> Pinned clone: `github/sec-bench/` @ `31eb434` (see `github/PINNED_COMMITS.txt`). License: MIT (see LICENSE). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Automated benchmarking of LLM agents on real-world software-security tasks (NeurIPS 2025, UIUC/Purdue): builds verified vulnerability instances from OSV/CVE + OSS-Fuzz, then evaluates agents at **PoC generation** and **patching** (`secb/evaluator/eval_instances.py --type {patch,poc}`, agents: swea/openhands/aider/smolagents).

## 2. Key results

- Framework results are per-agent/per-split leaderboard numbers (sec-bench.github.io), not a single headline rate in this repo. Precondition it does assert: instances are SecVerifier-verified (sanitizer error pre-patch, none post-patch) before use (`secb/evaluator/build_eval_instances.py`).

## 3. Architecture

- Preprocessor: `secb/preprocessor/{seed,report,project}.py` (OSV→reports→project configs, driven by `run_preprocessor.sh`), `build_base_images.py` / `build_instance_images.py` from Jinja templates (`secb/preprocessor/templates/Dockerfile.*.j2`, `secb/evaluator/templates/`).
- Evaluator: `secb/evaluator/{build_eval_instances,eval_instances,view_poc_results,view_patch_results}.py`; config via `config.example.toml`; Python ≥3.12, Docker, >200GB disk recommended (README).
- No root Dockerfile for the harness (only per-instance templates) → directive-10 container.

## 4. Fit with rePorter

Its patch/poc dual evaluation and SecVerifier gating are the closest public analogue to VeriPort's oracle discipline; rePorter reuses the `patch` vs `poc` split to separate PoC-backportability from patch-applicability (directive 6, questions 1 vs 3).

## 5. Reproducibility notes

- Pinned @ `31eb434`. Needs GITHUB/GITLAB/OpenAI/Anthropic tokens + HF dataset for full runs; smoke test is CLI-import level only.
- Public CVEs → contamination risk for LLM agents, as with all benchmarks here.
