{ self, inputs, ... }:

let
  mkHost =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [ self.modules.nixos.host-imports ];
    };
in

{
  flake.nixosConfigurations.ojuny = mkHost "x86_64-linux";
  flake.nixosConfigurations.ojuny-aarch64 = mkHost "aarch64-linux";
}
