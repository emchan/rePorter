#!/usr/bin/env bash
# tests/clone_all.sh — Directive 1: clone all upstream repositories into github/
# Idempotent: skips repos already cloned; records outcome per repo.
set -uo pipefail

cd "$(dirname "$0")/.."
mkdir -p github
LOG=github/CLONE_LOG.txt
: > "$LOG"

declare -A REPOS=(
  [portgpt]=https://github.com/OS3Lab/patch-backporting.git
  [patch-dataset]=https://github.com/OS3Lab/patch_dataset.git
  [backportbench]=https://github.com/BackportBench/BackportBench.git
  [cybergym]=https://github.com/sunblaze-ucb/cybergym.git
  [cybergym-e2e]=https://github.com/sunblaze-ucb/cybergym-e2e.git
  [sec-bench]=https://github.com/SEC-bench/SEC-bench.git
  [fuzz4all]=https://github.com/fuzz4all/fuzz4all.git
  [oss-fuzz-gen]=https://github.com/google/oss-fuzz-gen.git
  [sherpa]=https://github.com/AIxCyberChallenge/sherpa.git
)

for name in "${!REPOS[@]}"; do
  url="${REPOS[$name]}"
  dest="github/$name"
  if [ -d "$dest/.git" ]; then
    echo "SKIP $name already cloned" | tee -a "$LOG"
    continue
  fi
  echo "CLONING $name $url" | tee -a "$LOG"
  if timeout 900 git clone "$url" "$dest" >>"$LOG" 2>&1; then
    commit=$(git -C "$dest" rev-parse --short HEAD)
    date=$(git -C "$dest" log -1 --format=%cs)
    echo "OK $name @ $commit ($date)" | tee -a "$LOG"
  else
    echo "FAIL $name $url" | tee -a "$LOG"
    rm -rf "$dest"
  fi
done

# Refresh submodules and record provenance (per README directive 1)
{
  echo "# Pinned commits recorded $(date -u +%FT%TZ)"
  for d in github/*/; do
    [ -d "$d/.git" ] || continue
    git -C "$d" submodule update --init --recursive --depth 1 >/dev/null 2>&1 || true
    echo "$d @ $(git -C "$d" rev-parse --short HEAD) ($(git -C "$d" log -1 --format=%cs))"
  done
} | tee github/PINNED_COMMITS.txt
