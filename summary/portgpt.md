# PortGPT (OS3Lab patch-backporting + patch-dataset)

> Pinned clone: `github/portgpt/` @ `c437600` (see `github/PINNED_COMMITS.txt`). License: MIT (see `github/portgpt/LICENSE`). Derived from the cloned source cited below, on 2026-12-30.


## 1. Overview

End-to-end LLM-agent system for automated security-patch backporting: given an upstream fix commit (version A → A-fixed) and a target release (version B), it adapts the patch, builds version B, and verifies with the project's test suite and a PoC oracle (`docs/PortGPT.pdf`, `README.md`). It also ships the substrate it was evaluated on: `github/patch-dataset/` (1,320 `config.yml` cases / 1,308 `real.patch` files across 42 project dirs, counted by `rglob` on 2026-12-30; each case has `config.yml` + optional `build.sh`/`test.sh`/`poc.sh` per that repo's README).

## 2. Key results

- Headline (README.md / repo table in ../README.md): **89.15% on 1,815 cases, 62.33% on 146 complex cases; 9 kernel patches merged** — IEEE S&P 2026; exact paper code is the `sp26-submission` tag, *not* necessarily the pinned clone (`c437600`). Substrate, model and attempt budget are in the paper, not in this repo — do not quote without them.

## 3. Architecture

- CLI: `cd src && python backporting.py --config example.yml` (`src/backporting.py`); agent/tool code in `src/agent/` (`invoke_llm.py`, `prompt.py`), project build/test tools in `src/tools/project.py`, sanity checks in `src/check/usage.py`.
- Unit tests: `test/test_hunk.py`, `test/test_patch.py`.
- Execution: upstream `Dockerfile` (python:3.10-slim, build toolchain, Docker CLI) — preferred per directive 10; `pdm install` / `requirements.txt`.
- Config per case: `project, project_url, new_patch, new_patch_parent, target_release, sanitizer, error_message, tag` (see `github/patch-dataset/README.md` diagram).

## 4. Fit with rePorter

Primary backporting system under test. rePorter borrows its config schema and build/test/poc script convention (`patch-dataset/<project>/<CVE>/`) as the per-patch feasibility substrate (directive 6), and benchmarks PortGPT's resolve rate per complexity class against clean `git apply` baselines.

## 5. Reproducibility notes

- Pinned: portgpt @ `c437600`, patch-dataset @ `e327ebb`.
- Requires an LLM API key (OpenAI/Azure in config) — smoke tests must not call it.
- Contamination risk: public CVEs/patches are in model training data; a resolve is not proof of generalization. Paper claims should be tied to the `sp26-submission` tag.
