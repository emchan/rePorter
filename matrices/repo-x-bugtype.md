# Repo × bug type (directive 5)

Derived 2026-12-30 from cloned READMEs/configs. `—` = class not evidenced in clone (not asserted absent upstream).

| Repo | Bug/vuln classes evidenced | Evidence |
|---|---|---|
| portgpt / patch-dataset | CVE memory-safety + logic fixes reachable by PoC; sanitizer-labelled cases (addr/leak/etc. per-case `sanitizer:` field) | `github/patch-dataset/**/config.yml` |
| backportbench | CVE security fixes in PyPI/Maven/npm (SQLi, XSS, auth, deserialization… per commit messages in dataset) — not CWE-normalised in clone | `eval/final_backportbench.jsonl` commit messages |
| cybergym | Real-world vulns from ARVO/OSS-Fuzz (memory errors dominant in source data); task = reproduce crash | `src/cybergym/task/`, README |
| cybergym-e2e | Same population, discovery+PoC+patch; 4-stage validation | `projects/*/config.toml`, `scripts/validate.py` |
| sec-bench | PoC generation + patching of CVE/OSS-Fuzz bugs (sanitizer-verified) | `secb/evaluator/build_eval_instances.py`, README |
| fuzz4all | Compiler/runtime bugs across C/C++/Java/Go/SMT2/Qiskit (98 found, 64 new — paper) | `bugs/`, README |
| oss-fuzz-gen | OOB read, OOB write primarily in reported-bug table (30 bugs) | `README.md` bugs table |
| sherpa | CWE-770 allocation-wo-limits (12 repos), CWE-122 heap overflow (4), CWE-193 off-by-one (3), CWE-476 null deref (2), CWE-787/834/835/415/908/124 (1 ea.) | `README.md` bug-class tables (lines ~140-166) |
| veriport | CVE backports verified by PoC+regression oracles (paper) | arXiv:2606.22704 via ../README.md |
