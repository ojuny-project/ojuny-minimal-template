{
  description = "Ojuny minimal template - the smallest installable and bootable template";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
  };

  outputs =
    inputs@{ self, ... }:
    let
      hydraPkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
      hydraLib = inputs.nixpkgs.lib;
      hydraPackageNames = builtins.attrNames (
        hydraLib.filterAttrs (_: hydraLib.isDerivation) (self.packages.x86_64-linux or { })
      );
      hydraConfigNames = builtins.attrNames (
        hydraLib.filterAttrs (
          _: config: (config.pkgs.stdenv.hostPlatform.system or null) == "x86_64-linux"
        ) (self.nixosConfigurations or { })
      );
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        (inputs.import-tree ./modules)
        inputs.flake-parts.flakeModules.modules
        ./tests/inventory-checks.nix
        ./tests/light-nix/checks.nix
      ];

      systems = [ "x86_64-linux" ];

      perSystem =
        { pkgs, ... }:
        let
          generateHw = pkgs.writeShellApplication {
            name = "generate-hw";
            runtimeInputs = [
              pkgs.python3
              pkgs.nixos-install-tools
              pkgs.nixos-facter
              pkgs.coreutils
              pkgs.gnused
              pkgs.gnugrep
              pkgs.util-linux
              pkgs.sudo
            ];
            text = builtins.readFile ./scripts/generate-hw.sh;
          };

          prepareRepo = pkgs.writeShellApplication {
            name = "prepare-repo";
            runtimeInputs = [ pkgs.python3 ];
            text = ''
              export PYTHONPATH=${./scripts}''${PYTHONPATH:+:$PYTHONPATH}
              exec python3 ${./scripts/prepare-repo.py} "$@"
            '';
          };

          regenerateHardware = pkgs.writeShellApplication {
            name = "regenerate-hardware";
            runtimeInputs = [
              pkgs.bash
              pkgs.coreutils
              pkgs.gnugrep
              pkgs.gnused
              pkgs.nixos-facter
              pkgs.nixos-install-tools
              pkgs.python3
              pkgs.util-linux
            ];
            text = ''
              export OJUNY_GENERATE_HW="${generateHw}/bin/generate-hw"
              ${builtins.readFile ./scripts/regenerate-hardware.sh}
            '';
          };

          generate-user = pkgs.writeShellApplication {
            name = "generate-user";
            runtimeInputs = [
              pkgs.python3
              pkgs.mkpasswd
              pkgs.coreutils
            ];
            text = builtins.readFile ./scripts/generate-user.sh;
          };

          create-new-system = pkgs.writeShellApplication {
            name = "create-new-system";
            runtimeInputs = [
              pkgs.python3
              pkgs.coreutils
            ];
            text = builtins.readFile ./scripts/create-new-system.sh;
          };

          check-src = pkgs.runCommand "ojuny-check-src" { } ''
            mkdir -p $out
            cp ${./scripts/check-template.py} $out/check-template.py
            cp ${./scripts/flake_structure.py} $out/flake_structure.py
          '';

          check-template = pkgs.writeShellApplication {
            name = "check-template";
            runtimeInputs = [
              pkgs.python3
              pkgs.nix
            ];
            text = ''
              export TEMPLATE_ROOT=${./.}
              exec python3 ${check-src}/check-template.py --root "$TEMPLATE_ROOT" "$@"
            '';
          };
        in
        {
          apps = {
            generate-hw = {
              type = "app";
              program = "${generateHw}/bin/generate-hw";
            };
            prepare-repo = {
              type = "app";
              program = "${prepareRepo}/bin/prepare-repo";
            };
            regenerate-hardware = {
              type = "app";
              program = "${regenerateHardware}/bin/regenerate-hardware";
            };
            generate-user = {
              type = "app";
              program = "${generate-user}/bin/generate-user";
            };
            create-new-system = {
              type = "app";
              program = "${create-new-system}/bin/create-new-system";
            };
            check = {
              type = "app";
              program = "${check-template}/bin/check-template";
            };
            setup = {
              type = "app";
              program = "${
                pkgs.writeShellApplication {
                  name = "setup";
                  runtimeInputs = [
                    pkgs.python3
                    pkgs.nixos-install-tools
                    pkgs.nix
                    pkgs.git
                    pkgs.coreutils
                    pkgs.gnused
                    pkgs.gnugrep
                    pkgs.systemd
                    pkgs.sudo
                    generateHw
                    generate-user
                    create-new-system
                  ];
                  text = builtins.readFile ./scripts/setup.sh;
                }
              }/bin/setup";
            };
          };

          checks.template =
            pkgs.runCommand "check-template-static"
              {
                nativeBuildInputs = [ pkgs.python3 ];
              }
              ''
                python3 ${check-src}/check-template.py --root ${./.} --static
                touch $out
              '';
        };

      flake.hydraJobs.x86_64-linux =
        builtins.listToAttrs (
          map (name: { name = name; value = self.packages.x86_64-linux.${name}; }) hydraPackageNames
        )
        // builtins.listToAttrs (
          map (name: {
            name = "system-${name}";
            value = self.nixosConfigurations.${name}.config.system.build.toplevel;
          }) hydraConfigNames
        )
        // {
          full = hydraPkgs.linkFarm "ojuny-minimal-template-full" (
            map (name: {
              name = "package-${name}";
              path = self.packages.x86_64-linux.${name};
            }) hydraPackageNames
            ++ map (name: {
              name = "nixos-${name}";
              path = self.nixosConfigurations.${name}.config.system.build.toplevel;
            }) hydraConfigNames
          );
          checks = self.checks.x86_64-linux;
        };
    };
}
