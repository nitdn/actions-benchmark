#!/usr/bin/env bash
# Usage: run.sh <label> [iterations]
# Each step runs one untimed-for-statistics warm-up first (reported as "warmup_s"), then <iterations> samples.
# Measures, on the current machine:
#   fetch  - downloading the flake inputs (nixpkgs tarball)
#   eval   - evaluating the closure's derivation with a cold eval cache
#   subst  - substituting the whole closure from the binary cache into an empty store
# Writes results/nix-<label>.json
set -euo pipefail

label="${1:?label required}"
iters="${2:-10}"
results="${RESULTS_DIR:-$PWD/results}"
mkdir -p "$results"

nix_() { nix --extra-experimental-features 'nix-command flakes' "$@"; }
now() { date +%s.%N; }
elapsed() { echo "$(now) - $1" | bc -l; }

system="$(nix_ eval --impure --raw --expr builtins.currentSystem)"
attr="path:.#packages.${system}.closure"

# 1. fetch inputs (one sample: a second fetch would be served from the local tarball cache)
s=$(now)
nix_ flake archive path:. >/dev/null
fetch_t=$(elapsed "$s")
printf 'fetch: %.2fs\n' "$fetch_t" >&2

# 2. cold-cache evaluation
eval_times=()
eval_warm=0
for i in $(seq 0 "$iters"); do
  s=$(now)
  nix_ eval --no-eval-cache --raw "${attr}.drvPath" >/dev/null
  t=$(elapsed "$s")
  if [ "$i" -eq 0 ]; then
    eval_warm="$t"; printf 'eval warm-up (discarded): %.2fs\n' "$t" >&2
  else
    printf 'eval %s: %.2fs\n' "$i" "$t" >&2
    eval_times+=("$t")
  fi
done

# 3. substitution into an emptied store
subst_times=()
subst_warm=0
size=0
for i in $(seq 0 "$iters"); do
  nix_ store gc >/dev/null 2>&1 || true
  # re-instantiate after gc (not timed) so only substitution is measured
  drv="$(nix_ eval --raw "${attr}.drvPath")"
  s=$(now)
  nix_ build --no-link --print-out-paths "${drv}^*" >/dev/null
  t=$(elapsed "$s")
  size=$(nix_ path-info -S "$(nix_ eval --raw "${attr}.outPath")" | awk '{print $2}')
  if [ "$i" -eq 0 ]; then
    subst_warm="$t"; printf 'substitute warm-up (discarded): %.2fs\n' "$t" >&2
  else
    printf 'substitute %s: %.2fs (closure %s bytes)\n' "$i" "$t" "$size" >&2
    subst_times+=("$t")
  fi
done

python3 - "$label" "$system" "$size" "$fetch_t" "$iters" "$eval_warm" "$subst_warm" "${eval_times[@]}" "${subst_times[@]}" \
  >"$results/nix-$label.json" <<'PY'
import json, statistics, subprocess, sys
label, system, size, fetch, n, ew, sw, *rest = sys.argv[1:]
n = int(n)
ev = [float(x) for x in rest[:n]]
su = [float(x) for x in rest[n:]]
def stats(v, warm):
    return {"warmup_s": float(warm), "samples_s": v, "median_s": statistics.median(v), "min_s": min(v), "max_s": max(v)}
print(json.dumps({
    "benchmark": "nix",
    "runner": label,
    "system": system,
    "nix": subprocess.check_output(["nix", "--version"], text=True).strip(),
    "closure_bytes": int(size),
    "fetch_inputs_s": float(fetch),
    "eval": stats(ev, ew),
    "substitute": stats(su, sw),
}, indent=2))
PY
cat "$results/nix-$label.json"
