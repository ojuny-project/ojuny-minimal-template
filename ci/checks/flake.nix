{
  description = "ojuny-minimal-template checks CI target";

  inputs.target.url = "path:../..";
  inputs.nixpkgs.follows = "target/nixpkgs";

  outputs =
    { self, target, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      mkFull =
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;
          testArgs = { inherit target pkgs lib system; };
          lightChecks = import (target.outPath + "/tests/light-nix/checks.nix") testArgs;
          inventoryChecks = import (target.outPath + "/tests/inventory-checks.nix") testArgs;
          checks = (target.checks.${system} or { }) // lightChecks.checks // inventoryChecks.checks;
        in
        pkgs.linkFarm "ojuny-minimal-template-checks-full-${system}" (
          lib.mapAttrsToList (name: check: { inherit name; path = check; }) checks
        );
    in
    {
      hydraJobs = builtins.listToAttrs (
        map (system: {
          name = system;
          value = { full = mkFull system; };
        }) systems
      );
    };
}
