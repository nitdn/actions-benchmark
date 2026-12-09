{
  description = "Closure used to benchmark Nix substitution and evaluation on CI runners";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: {
        # A mid-sized closure made only of binary-cache packages, so the
        # build step is dominated by substitution rather than compilation.
        closure = pkgs.buildEnv {
          name = "benchmark-closure";
          paths = with pkgs; [
            python3
            nodejs
            go
            git
            ffmpeg-headless
            postgresql
            gcc
          ];
        };
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.closure;
      });
    };
}
