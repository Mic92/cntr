{
  description = "A container debugging tool based on FUSE";

  inputs = {
    nixpkgs.url = "git+https://github.com/NixOS/nixpkgs?shallow=1&ref=nixpkgs-unstable";

    fenix.url = "github:nix-community/fenix";
    fenix.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      fenix,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "riscv64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      treefmt = forAllSystems (pkgs: import ./treefmt.nix { inherit pkgs; });
    in
    {
      packages = forAllSystems (
        pkgs:
        lib.optionalAttrs (!pkgs.stdenv.isDarwin) rec {
          cntr = pkgs.callPackage ./default.nix {
            inherit self;
            inherit (pkgs) pkgsStatic;
          };
          default = cntr;
        }
      );

      formatter = treefmt;

      devShells = forAllSystems (pkgs: {
        default = pkgs.callPackage ./devshell.nix { inherit fenix; };
      });

      checks = forAllSystems (
        pkgs:
        pkgs.callPackages ./checks.nix {
          packages = self.packages.${pkgs.stdenv.hostPlatform.system};
          formatting = treefmt.${pkgs.stdenv.hostPlatform.system}.check self;
        }
      );
    };
}
