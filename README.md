# actions-benchmark

Benchmarks of GitHub-hosted x86 (`ubuntu-26.04`) and arm (`ubuntu-26.04-arm`) runners.

| Workflow | What it measures |
|---|---|
| `compile-bench` | Wall-clock time to compile a generated C code base (40 units x 60 functions, `gcc -O2`, all cores). Same input on both architectures. |
| `nix-bench` | For the closure in `flake.nix`: fetching flake inputs, cold-cache `nix eval`, and substituting the full closure from cache.nixos.org into an empty store. |

Both run on every push to any branch (when benchmark-related files change), so pull requests get a fresh result per push, and can also be started from the Actions tab (`workflow_dispatch`). Results appear in the job summary and as JSON artifacts.

## Notes

- `flake.lock` is committed so every run, on both architectures, uses the same nixpkgs revision. Update it deliberately with `nix flake update`.
- No Nix cache action is used on purpose; it would hide the substitution cost.
- Local run: `bench/compile/run.sh local` or `bench/nix/run.sh local` (writes `results/`).
- `nix-bench` discards one warm-up run per step (reported as `warmup_s` in the JSON) and defaults to 10 timed iterations; override with the `iterations` input.
