# SHERPA

> Pinned clone: `github/sherpa/` @ `bf5ef12` (see `github/PINNED_COMMITS.txt`). License: MIT (see LICENSE). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Security Harness Engineering for Robust Program Analysis (AIxCC): LLM pipeline that identifies attacker-controlled entry points (top-level parsers/APIs on untrusted data) in OSS-Fuzz projects and generates fuzz harnesses for them, then triages crashes into maintainer-ready reports (`harness_generator/{batch_generate.py,src/{harness_generator,codex_helper,fuzz_unharnessed_repo}.py}`, targets in `harness_generator/yamls/{leveldb,c-projects}.yaml`, `Makefile` targets `setup`/`leveldb`/`run-script`).

## 2. Key results

- README: **127+ raw crashes → 18 validated CVE-class bugs, ~67% precision** after LLM filtering of 100+ false positives. Bug-class table in README (see `matrices/repo-x-bugtype.md`): CWE-770 (12 repos), CWE-122 (4), CWE-193 (3), CWE-476 (2), CWE-787/834/835/415/908/124 (1 each).

## 3. Architecture

- `make setup` (venv from `harness_generator/requirements.txt`: PyYAML, GitPython, python-dotenv) or `setup-env.sh` (+ `codex` binary); `make leveldb` requires `OPENAI_API_KEY` and a running Docker daemon.
- No Dockerfile upstream → directive-10 container. Worked example: `leveldb_writeup/` (workflow + crash artifacts).

## 4. Fit with rePorter

Harness engineering is the missing middle of backport verification: most legacy targets have no fuzzer, hence no PoC oracle. SHERPA's entry-point-first harness generation is how rePorter would manufacture directive-6 question-3 evidence for unharnessed targets.

## 5. Reproducibility notes

- Pinned @ `bf5ef12`. Requires OpenAI API + Docker for real runs. Precision claim is post-human-triage (27 high-signal crashes) — quote with that condition.
