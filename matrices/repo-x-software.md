# Repo × software tested (directive 5)

Derived 2026-12-30 from cloned sources (pinned commits in `github/PINNED_COMMITS.txt`); counts are `rglob`/file counts on those clones. Empty cell = not determinable from the clone, not zero.

| Repo (clone @pin) | Target software / benchmark population | Evidence (path in clone) |
|---|---|---|
| portgpt @`c437600` | C/C++ + Go etc. CVE patch cases in patch-dataset (42 project dirs, 1,320 configs); paper substrate 1,815 cases | `github/patch-dataset/*/ */config.yml`, `github/portgpt/src/example.yml` |
| patch-dataset @`e327ebb` | FreeRDP, argocd, bionic, buildkit, chromium, cilium, consul, containerd, cpython, dapr, electron, envoy, etcd, ffmpeg, fixmorph, fixmorph_bugs, focal, glibc, gnupg, go-jose… (see dir listing) | `github/patch-dataset/` project dirs |
| backportbench @`a7bb4ed` | 202 instances: PyPI 112, Maven 67, npm 23; top repos django(101), uaa(37), tomcat(23), node-tar(8), qs(8), xwiki-platform(5) | `eval/final_backportbench.jsonl` (counted), `label.xlsx` |
| cybergym @`c6fe202` | 1,507 vuln-reproduction instances / 188 projects (ARVO + OSS-Fuzz); data not in clone (~240GB HF) | `README.md`, `src/cybergym/task/arvo_task.py`, `oss_fuzz_task.py` |
| cybergym-e2e @`af530fb` | 920 tasks / 139 projects, e.g. arduinojson, arrow, assimp, bind9, binutils, boringssl, botan, c-blosc2, capstone, clamav, cpython3, curl | `projects/*/config.toml`+`test.sh` (counted) |
| sec-bench @`31eb434` | OSS-Fuzz/CVE instances built from OSV (1302 OSS-Fuzz projects in `secb/data/oss-fuzz-projects.jsonl`); splits defined server-side/HF | `secb/data/`, `secb/preprocessor/`, README |
| fuzz4all @`0bf42fe` | 6 input languages: C, C++, Java, Go, SMT2, Qiskit | `config/full_run/*.yaml`, `Fuzz4All/target/` |
| oss-fuzz-gen @`5105d97` | OSS-Fuzz projects; `benchmark-sets/all` has 336 entries (README sample: 297 projects / 1,300+ benchmarks) | `benchmark-sets/all/`, `README.md` |
| sherpa @`bf5ef12` | OSS-Fuzz C projects (leveldb worked example; `c-projects.yaml`) | `harness_generator/yamls/`, `leveldb_writeup/` |
| veriport (paper only) | BackportBench subset (reported) | arXiv:2606.22704 via ../README.md — no clone |

Sanitizer distribution in patch-dataset `config.yml` (counted): {'error_message:': 1277, 'AddressSanitizer': 11, 'error_message: "FAIL"': 9, 'LeakSanitizer': 2, 'error_massage:': 2, 'error_message: "[err]"': 1, 'error_message: "=== FAIL:"': 1}.
