#!/usr/bin/env python3
"""Turn results/*.json into a Markdown table (stdout)."""
import json
import pathlib
import sys

rows = [json.loads(p.read_text()) for p in sorted(pathlib.Path(sys.argv[1]).rglob("*.json"))]

compile_rows = [r for r in rows if r["benchmark"] == "compile"]
nix_rows = [r for r in rows if r["benchmark"] == "nix"]

if compile_rows:
    print("### Compile (median of N, lower is better)\n")
    print("| Runner | Arch | CPUs | GCC | Median (s) | Min (s) | Max (s) |")
    print("|---|---|---|---|---|---|---|")
    for r in compile_rows:
        print(f"| {r['runner']} | {r['arch']} | {r['cpus']} | {r['gcc']} | "
              f"{r['median_s']:.2f} | {r['min_s']:.2f} | {r['max_s']:.2f} |")
    print()

if nix_rows:
    print("### Nix (lower is better)\n")
    print("| Runner | System | Closure (MiB) | Fetch inputs (s) | Eval median (s) | Substitute median (s) |")
    print("|---|---|---|---|---|---|")
    for r in nix_rows:
        print(f"| {r['runner']} | {r['system']} | {r['closure_bytes'] / 2**20:.0f} | "
              f"{r['fetch_inputs_s']:.2f} | {r['eval']['median_s']:.2f} | {r['substitute']['median_s']:.2f} |")
    print()
