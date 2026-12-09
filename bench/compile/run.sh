#!/usr/bin/env bash
# Usage: run.sh <label> [files] [funcs-per-file] [iterations]
# Compiles a generated C code base with all cores and writes results/<label>.json
set -euo pipefail

label="${1:?label required}"
files="${2:-40}"
funcs="${3:-60}"
iters="${4:-5}"

here="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
results="${RESULTS_DIR:-$PWD/results}"
mkdir -p "$results"
trap 'rm -rf "$work"' EXIT

python3 "$here/gen.py" "$work/src" "$files" "$funcs"
cd "$work/src"
jobs="$(nproc)"
times=()
for i in $(seq 1 "$iters"); do
  rm -f ./*.o app
  start=$(date +%s.%N)
  ls ./*.c | xargs -P "$jobs" -I{} gcc -O2 -c {} -o {}.o
  gcc ./*.o -o app -lm
  end=$(date +%s.%N)
  t=$(echo "$end - $start" | bc -l)
  printf 'iteration %s: %.2fs\n' "$i" "$t" >&2
  times+=("$t")
done
./app >/dev/null

python3 - "$label" "$jobs" "$files" "$funcs" "${times[@]}" >"$results/compile-$label.json" <<'PY'
import json, platform, statistics, subprocess, sys
label, jobs, files, funcs, *t = sys.argv[1:]
t = [float(x) for x in t]
print(json.dumps({
    "benchmark": "compile",
    "runner": label,
    "arch": platform.machine(),
    "cpus": int(jobs),
    "gcc": subprocess.check_output(["gcc", "-dumpfullversion"], text=True).strip(),
    "units": int(files),
    "functions_per_unit": int(funcs),
    "samples_s": t,
    "median_s": statistics.median(t),
    "min_s": min(t),
    "max_s": max(t),
}, indent=2))
PY
cat "$results/compile-$label.json"
