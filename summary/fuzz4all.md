# Fuzz4All

> Pinned clone: `github/fuzz4all/` @ `0bf42fe` (see `github/PINNED_COMMITS.txt`). License: CC-BY-4.0 (see LICENSE). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Universal LLM-as-fuzzer (ICSE 2024): one autoprompting + LLM-fuzzing loop across six input languages — C, C++, Java, Go, SMT2, Qiskit/Python (`config/full_run/{c_std,cpp_23,java_std,go_std,smt_general,qiskit_opt_and_qasm}.yaml`, `Fuzz4All/fuzz.py`, `Fuzz4All/model.py`, `Fuzz4All/target/`).

## 2. Key results

- **98 bugs found, 64 previously unknown** (../README.md table; ICSE'24 paper arXiv:2308.04748). Conditions (starcoderbase-class local model or GPT-4 autoprompting, per-target budgets) are in the paper/`README_artifact.md`, not reproduced here.

## 3. Architecture

- CLI: `python Fuzz4All/fuzz.py --config config/cpp_demo.yaml main_with_config --folder outputs/ --batch_size N --model_name … --target <compiler>` (click; `scripts/demo_run.sh`).
- Models: local starcoderbase (GPU) or `ollama/*`, GPT-4 for autoprompting (`OPENAI_API_KEY`); env `FUZZING_MODEL/FUZZING_DEVICE/FUZZING_BATCH_SIZE`.
- No Dockerfile in repo (artifact image on DockerHub/Zenodo per README) → directive-10 container; warn: LLM output is untrusted code, run sandboxed.

## 4. Fit with rePorter

Fuzzing-phase workload for profiling (directive 7) and a source of fresh PoCs: a backport whose PoC cannot be regenerated is only weakly verified, so Fuzz4All-style input generation closes directive 6 question 3 for cases without shipped PoCs.

## 5. Reproducibility notes

- Pinned @ `0bf42fe`. Heavy deps (`requirements.txt`: torch, transformers, qiskit==0.43.1…) and GPU expected upstream; container smoke test stays at import/CLI level.
