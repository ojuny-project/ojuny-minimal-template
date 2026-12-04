{ self, inputs, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      inherit (pkgs) lib;

      flakeText = builtins.readFile ../../flake.nix;

      host = self.nixosConfigurations.ojuny;
      cfg = host.config;
      extended = extra: (host.extendModules { modules = [ extra ]; }).config;

      runCheck =
        id: ok:
        pkgs.runCommand "inventory-${id}" { } (
          if ok then
            "touch $out"
          else
            ''
              echo "inventory check ${id} failed" >&2
              exit 1
            ''
        );

      runScript = id: script: pkgs.runCommand "inventory-${id}" { } script;

      programOf = name: self.apps.x86_64-linux.${name}.program;

      wrapperProvides =
        id: app: packages:
        runScript id ''
          path_line=$(grep -m1 '^export PATH=' ${programOf app})
          for package in ${lib.concatStringsSep " " packages}; do
            printf '%s\n' "$path_line" | grep -Eq "/[a-z0-9]{32}-$package(-|/)" || {
              echo "inventory check ${id}: missing $package in PATH" >&2
              exit 1
            }
          done
          touch $out
        '';

      normalAccounts = builtins.filter (name: cfg.users.users.${name}.isNormalUser or false) (
        builtins.attrNames cfg.users.users
      );
    in
    {
      checks = {
        # INVENTORY: flake.1.1
        inventory-flake-1-1 = runCheck "flake-1-1" (
          lib.hasInfix "description = \"Ojuny minimal template - the smallest installable and bootable template\";" flakeText
        );

        # INVENTORY: flake.1.2
        inventory-flake-1-2 = runCheck "flake-1-2" (
          builtins.attrNames (removeAttrs inputs [ "self" ]) == [
            "flake-parts"
            "import-tree"
            "nixpkgs"
          ]
          && lib.hasInfix "nixpkgs.url = \"github:nixos/nixpkgs/nixos-unstable\";" flakeText
          && lib.hasInfix "flake-parts.url = \"github:hercules-ci/flake-parts\";" flakeText
          && lib.hasInfix "import-tree.url = \"github:vic/import-tree\";" flakeText
        );

        # INVENTORY: flake.1.3
        inventory-flake-1-3 = runCheck "flake-1-3" (
          lib.hasSuffix "/bin/generate-hw" self.apps.x86_64-linux.generate-hw.program
        );

        # INVENTORY: flake.1.4
        inventory-flake-1-4 = runCheck "flake-1-4" (
          builtins.attrNames self.nixosConfigurations == [ "ojuny" ]
          && !(lib.hasInfix "modules/00-host.nix" flakeText)
        );

        # INVENTORY: flake.1.5
        inventory-flake-1-5 = runCheck "flake-1-5" (builtins.attrNames self.apps == [ "x86_64-linux" ]);

        # INVENTORY: flake.2.1
        inventory-flake-2-1 = runCheck "flake-2-1" (
          lib.elem "ojuny" (builtins.attrNames self.nixosConfigurations)
        );

        # INVENTORY: flake.2.2
        inventory-flake-2-2 = runCheck "flake-2-2" (cfg.nixpkgs.system == "x86_64-linux");

        # INVENTORY: flake.2.4
        inventory-flake-2-4 = runCheck "flake-2-4" (lib.hasSuffix ".drv" cfg.system.build.toplevel.drvPath);

        # INVENTORY: flake.2.5
        inventory-flake-2-5 = runCheck "flake-2-5" (
          builtins.length (builtins.attrNames self.nixosConfigurations) == 1
        );

        # INVENTORY: flake.3.1
        inventory-flake-3-1 = runCheck "flake-3-1" (
          lib.hasSuffix "/bin/generate-hw" self.apps.x86_64-linux.generate-hw.program
        );

        # INVENTORY: flake.3.2
        inventory-flake-3-2 = runCheck "flake-3-2" (
          lib.hasSuffix "/bin/generate-user" self.apps.x86_64-linux.generate-user.program
        );

        # INVENTORY: flake.3.3
        inventory-flake-3-3 = runCheck "flake-3-3" (
          lib.hasSuffix "/bin/create-new-system" self.apps.x86_64-linux.create-new-system.program
        );

        # INVENTORY: flake.3.4
        inventory-flake-3-4 = wrapperProvides "flake-3-4" "generate-hw" [
          "python3"
          "nixos-install-tools"
          "nixos-facter"
          "coreutils"
          "gnused"
          "gnugrep"
          "util-linux"
          "sudo"
        ];

        # INVENTORY: flake.3.5
        inventory-flake-3-5 = wrapperProvides "flake-3-5" "generate-user" [
          "python3"
          "mkpasswd"
          "coreutils"
        ];

        # INVENTORY: flake.3.6
        inventory-flake-3-6 = wrapperProvides "flake-3-6" "create-new-system" [
          "python3"
          "coreutils"
        ];

        # INVENTORY: flake.4.1
        inventory-flake-4-1 = runCheck "flake-4-1" (
          lib.hasSuffix "/bin/regenerate-hardware" self.apps.x86_64-linux.regenerate-hardware.program
        );

        # INVENTORY: flake.4.3
        inventory-flake-4-3 = wrapperProvides "flake-4-3" "regenerate-hardware" [
          "bash"
          "coreutils"
          "gnugrep"
          "gnused"
          "nixos-facter"
          "nixos-install-tools"
          "python3"
          "util-linux"
        ];

        # INVENTORY: flake.5.1
        inventory-flake-5-1 = runCheck "flake-5-1" (
          lib.hasSuffix "/bin/prepare-repo" self.apps.x86_64-linux.prepare-repo.program
        );

        # INVENTORY: flake.5.3
        inventory-flake-5-3 = wrapperProvides "flake-5-3" "prepare-repo" [ "python3" ];

        # INVENTORY: flake.6.1
        inventory-flake-6-1 = runCheck "flake-6-1" (
          lib.hasSuffix "/bin/check-template" self.apps.x86_64-linux.check.program
        );

        # INVENTORY: flake.6.3
        inventory-flake-6-3 = runScript "flake-6-3" ''
          src=$(grep -m1 -oE '/nix/store/[a-z0-9]{32}-ojuny-check-src' ${programOf "check"})
          test -n "$src"
          test -f "$src/check-template.py"
          test -f "$src/flake_structure.py"
          touch $out
        '';

        # INVENTORY: flake.6.5
        inventory-flake-6-5 = wrapperProvides "flake-6-5" "check" [
          "python3"
          "nix"
        ];

        # INVENTORY: flake.7.1
        inventory-flake-7-1 = runCheck "flake-7-1" (
          lib.hasSuffix "/bin/setup" self.apps.x86_64-linux.setup.program
        );

        # INVENTORY: flake.7.3
        inventory-flake-7-3 = wrapperProvides "flake-7-3" "setup" [
          "python3"
          "nixos-install-tools"
          "nix"
          "git"
          "coreutils"
          "gnused"
          "gnugrep"
          "systemd"
          "sudo"
          "generate-hw"
          "generate-user"
          "create-new-system"
        ];

        # INVENTORY: flake.9.1
        inventory-flake-9-1 = runCheck "flake-9-1" (
          builtins.attrNames self.hydraJobs.x86_64-linux == [
            "checks"
            "full"
          ]
          &&
            builtins.attrNames self.hydraJobs.x86_64-linux.checks == builtins.attrNames self.checks.x86_64-linux
        );

        # INVENTORY: flake.9.2
        inventory-flake-9-2 = runCheck "flake-9-2" (
          builtins.attrNames self.hydraJobs == [ "x86_64-linux" ]
        );

        # INVENTORY: modules.1.6
        inventory-modules-1-6 = runCheck "modules-1-6" (
          [
            cfg.networking.hostName
            cfg.networking.networkmanager.enable
            cfg.fileSystems."/".device
            cfg.boot.loader.grub.devices
            cfg.users.users.user.isNormalUser
          ] == [
            "ojuny"
            true
            "/dev/sda1"
            [ "/dev/sda" ]
            true
          ]
        );

        # INVENTORY: modules.2.1
        inventory-modules-2-1 = runCheck "modules-2-1" (host.options.ojuny.repoPath.type.name == "str");

        # INVENTORY: modules.2.2
        inventory-modules-2-2 = runCheck "modules-2-2" (
          host.options.ojuny.repoPath.default == "repos/nix-flake"
        );

        # INVENTORY: modules.2.3
        inventory-modules-2-3 = runCheck "modules-2-3" (cfg.ojuny.repoPath == "repos/nix-flake");

        # INVENTORY: modules.2.4
        inventory-modules-2-4 = runCheck "modules-2-4" (
          !(builtins.tryEval (
            builtins.deepSeq (extended { ojuny.repoPath = "/tmp/other"; }).ojuny.repoPath true
          )).success
        );

        # INVENTORY: modules.3.1
        inventory-modules-3-1 = runCheck "modules-3-1" (host.options.ojuny.primaryUser.type.name == "str");

        # INVENTORY: modules.3.2
        inventory-modules-3-2 = runCheck "modules-3-2" (host.options.ojuny.primaryUser.default == "user");

        # INVENTORY: modules.3.3
        inventory-modules-3-3 = runCheck "modules-3-3" (cfg.ojuny.primaryUser == "user");

        # INVENTORY: modules.3.4
        inventory-modules-3-4 = runCheck "modules-3-4" (
          let
            withPrimary = extended { ojuny.primaryUser = "alice"; };
          in
          [
            withPrimary.ojuny.primaryUser
            (withPrimary.users.users ? user)
            (withPrimary.users.users ? alice)
          ] == [
            "alice"
            true
            false
          ]
        );

        # INVENTORY: modules.4.1
        inventory-modules-4-1 = runCheck "modules-4-1" (cfg.networking.hostName == "ojuny");

        # INVENTORY: modules.4.2
        inventory-modules-4-2 = runCheck "modules-4-2" (cfg.system.stateVersion == "26.11");

        # INVENTORY: modules.4.3
        inventory-modules-4-3 = runCheck "modules-4-3" (cfg.system.nixos.distroName == "Ojuny");

        # INVENTORY: modules.4.4
        inventory-modules-4-4 = runCheck "modules-4-4" (cfg.system.nixos.distroId == "ojuny");

        # INVENTORY: modules.4.5
        inventory-modules-4-5 = runCheck "modules-4-5" (cfg.time.timeZone == "UTC");

        # INVENTORY: modules.4.6
        inventory-modules-4-6 = runCheck "modules-4-6" (cfg.i18n.defaultLocale == "en_US.UTF-8");

        # INVENTORY: modules.4.7
        inventory-modules-4-7 = runCheck "modules-4-7" (cfg.console.keyMap == "us");

        # INVENTORY: modules.5.1
        inventory-modules-5-1 = runCheck "modules-5-1" (
          lib.elem "nix-command" cfg.nix.settings.experimental-features
        );

        # INVENTORY: modules.5.2
        inventory-modules-5-2 = runCheck "modules-5-2" (
          lib.elem "flakes" cfg.nix.settings.experimental-features
        );

        # INVENTORY: modules.5.3
        inventory-modules-5-3 = runCheck "modules-5-3" (
          cfg.nix.settings.experimental-features == [
            "nix-command"
            "flakes"
          ]
        );

        # INVENTORY: modules.6.1
        inventory-modules-6-1 = runCheck "modules-6-1" (cfg.networking.networkmanager.enable);

        # INVENTORY: modules.6.2
        inventory-modules-6-2 = runCheck "modules-6-2" (
          lib.elem "multi-user.target" cfg.systemd.services.NetworkManager.wantedBy
        );

        # INVENTORY: modules.6.3
        inventory-modules-6-3 = runCheck "modules-6-3" (
          builtins.attrNames cfg.networking.interfaces == [ ]
          && cfg.networking.firewall.allowedTCPPorts == [ ]
          && cfg.networking.firewall.allowedUDPPorts == [ ]
        );

        # INVENTORY: modules.7.1
        inventory-modules-7-1 = runCheck "modules-7-1" (cfg.fileSystems."/".device == "/dev/sda1");

        # INVENTORY: modules.7.2
        inventory-modules-7-2 = runCheck "modules-7-2" (cfg.fileSystems."/".fsType == "ext4");

        # INVENTORY: modules.7.3
        inventory-modules-7-3 = runCheck "modules-7-3" (
          let
            replaced = extended {
              fileSystems."/".device = "/dev/sdb1";
              fileSystems."/".fsType = "xfs";
            };
          in
          [
            replaced.fileSystems."/".device
            replaced.fileSystems."/".fsType
          ] == [
            "/dev/sdb1"
            "xfs"
          ]
        );

        # INVENTORY: modules.7.4
        inventory-modules-7-4 = runCheck "modules-7-4" (builtins.attrNames cfg.fileSystems == [ "/" ]);

        # INVENTORY: modules.8.1
        inventory-modules-8-1 = runCheck "modules-8-1" (cfg.boot.loader.grub.enable);

        # INVENTORY: modules.8.2
        inventory-modules-8-2 = runCheck "modules-8-2" (cfg.boot.loader.grub.devices == [ "/dev/sda" ]);

        # INVENTORY: modules.8.3
        inventory-modules-8-3 = runCheck "modules-8-3" (
          let
            replaced = extended {
              boot.loader.grub.enable = false;
              boot.loader.grub.devices = [ "/dev/sdb" ];
            };
          in
          [
            replaced.boot.loader.grub.enable
            replaced.boot.loader.grub.devices
          ] == [
            false
            [ "/dev/sdb" ]
          ]
        );

        # INVENTORY: modules.9.1
        inventory-modules-9-1 = runCheck "modules-9-1" (cfg.users.users.user.isNormalUser);

        # INVENTORY: modules.9.2
        inventory-modules-9-2 = runCheck "modules-9-2" (
          lib.elem "networkmanager" cfg.users.users.user.extraGroups
          && lib.elem "wheel" cfg.users.users.user.extraGroups
        );

        # INVENTORY: modules.9.3
        inventory-modules-9-3 = runCheck "modules-9-3" (cfg.users.users.user.hashedPassword == "!");

        # INVENTORY: modules.9.4
        inventory-modules-9-4 = runCheck "modules-9-4" (
          cfg.users.users.user.openssh.authorizedKeys.keys == [ ]
        );

        # INVENTORY: modules.9.5
        inventory-modules-9-5 = runCheck "modules-9-5" (
          lib.hasPrefix "bash-" cfg.users.users.user.shell.name
        );

        # INVENTORY: modules.9.6
        inventory-modules-9-6 = runCheck "modules-9-6" (normalAccounts == [ "user" ]);
      };
    };
}
