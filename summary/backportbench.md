# BackportBench

> Pinned clone: `github/backportbench/` @ `a7bb4ed` (see `github/PINNED_COMMITS.txt`). License: MIT (see LICENSE). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

Multilingual benchmark for automated patch backporting: **202 tasks** from PyPI/Maven/npm (`eval/final_backportbench.jsonl`, counted 2026-12-30: pypi 112, maven 67, npm 23; top repos django 101, uaa 37, tomcat 23), each with executable Docker environments (images on DockerHub `backportbench/*`, e.g. `backportbench/django:220`) and test cases. Also the collection/curation pipeline that produced it (`collection/`, `label.xlsx` — 619 confirmed backports in `high_quality_backports.jsonl`).

## 2. Key results

- 202 executable instances (`eval/final_backportbench.jsonl`); 619 confirmed backports labelled in `label.xlsx` / `high_quality_backports.jsonl` (README.md). No success rate of its own — it is a benchmark, not a system.

## 3. Architecture

- Eval harness: `eval/backport_run_evaluation.py --mode eval --patch_list <patches.json> --output_path <dir>`; example fixtures in `eval/example_patches/` (`django_220`, `django_232`, `socket.io-parser_71`).
- Log parsers per ecosystem: `eval/backport_log_parsers/{maven,npm,pypi}.py`.
- Collection: `collection/{get_commit_ref_for_vuln,get_git_repos_clone,commit_filter,patch_test_filter,tag_backpropagation,generate_label_excel}.py`.
- No upstream Dockerfile in repo root → containerised under directive 10 (`tests/container/backportbench/`).

## 4. Fit with rePorter

The multilingual executable substrate for directive 6: its per-instance Docker images + test cases let rePorter score clean-applicability, AI-adaptability and test-case backportability on non-C targets that PortGPT's C-heavy patch-dataset misses.

## 5. Reproducibility notes

- Pinned @ `a7bb4ed`. Python 3.12 venv suggested upstream (`requirement.txt`, singular filename in repo).
- Evaluation pulls per-instance images from DockerHub — network + disk cost; smoke test only runs `--help`/dataset validation.
- Contamination risk: public CVE fixes; labels record backport extent, not difficulty for a specific model.
