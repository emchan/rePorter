# OSS-Fuzz-Gen (google)

> Pinned clone: `github/oss-fuzz-gen/` @ `5105d97` (see `github/PINNED_COMMITS.txt`). License: Apache-2.0 (see LICENSE). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Google's LLM-powered fuzz-target generation for OSS-Fuzz projects (C/C++/Java/Python): pipeline of analyzer/prototyper/execution agents generates, builds and runs fuzz targets, scored on compilability, crashes, runtime coverage and line-coverage diff vs human targets. **Upstream README states the repo is no longer maintained** — pinned as-is.

## 2. Key results

- Sample experiment (README, 2024-01-31): 1,300+ benchmarks from **297 projects** (`benchmark-sets/all` has 336 entries in this clone); valid (non-zero-coverage-gain) targets for **160 C/C++ projects**, max +29% line coverage; **30 new bugs reported** (README table: mostly OOB read/write).

## 3. Architecture

- `pipeline.py`, `run_all_experiments.py` / `run_one_experiment.py`, agents in `agent/`, prompts in `prompts/`, per-agent harness `agent_tests/` (`python3 -m agent_tests.agent_test -y <yaml> -f <func> -p <agents>`, `agent_tests/readme.md`).
- Benchmark sets: `benchmark-sets/{all,jvm-all,from-test-large,quick-test,…}`.
- Upstream root `Dockerfile` (debian:12 + gcloud + Docker-in-Docker for OSS-Fuzz) — preferred per directive 10, though heavy.

## 4. Fit with rePorter

The harness-generation engine: where SHERPA/Fuzz4All find inputs, OSS-Fuzz-Gen manufactures the target program that makes a backported patch fuzzable/regression-testable on OSS-Fuzz projects — directive 6 question 3 at scale.

## 5. Reproducibility notes

- Pinned @ `5105d97`. Needs VertexAI/OpenAI/Azure model access for real runs; smoke test is `agent_test --help` only. Unmaintained upstream — pin, don't chase.
