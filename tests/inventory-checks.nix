{ lib, ... }:
{
  perSystem =
    { pkgs, config, ... }:
    let
      missingSetupSource = lib.cleanSourceWith {
        src = ../.;
        filter = path: _type: !(builtins.match ".*/scripts/setup\\.sh" (toString path) != null);
      };
    in
    {
      # INVENTORY: flake.8.1
      checks.inventory-flake-8-1 =
        assert config.checks ? template;
        assert config.checks.template.name == "check-template-static";
        pkgs.runCommand "check-inventory-flake-8-1" { } ''
          touch $out
        '';

      # INVENTORY: flake.8.3
      checks.inventory-flake-8-3 =
        pkgs.runCommand "check-inventory-flake-8-3"
          {
            nativeBuildInputs = [ pkgs.python3 ];
          }
          ''
            status=0
            PYTHONPATH=${../scripts} python3 ${../scripts}/check-template.py \
              --root ${missingSetupSource} --static \
              > $TMPDIR/stdout 2> $TMPDIR/stderr || status=$?
            test "$status" -ne 0
            test ! -e $TMPDIR/check-template-static
            test ! -s $TMPDIR/stdout
            grep -F "invalid template: missing scripts/setup.sh" $TMPDIR/stderr
            touch $out
          '';

      # INVENTORY: flake.8.4
      checks.inventory-flake-8-4 =
        pkgs.runCommand "check-inventory-flake-8-4"
          {
            nativeBuildInputs = [ pkgs.python3 ];
          }
          ''
            status=0
            PYTHONPATH=${../scripts} python3 ${../scripts}/check-template.py \
              --root ${missingSetupSource} --static \
              > $TMPDIR/output 2>&1 || status=$?
            test "$status" -ne 0
            grep -F "invalid template: missing scripts/setup.sh" $TMPDIR/output
            touch $out
          '';

      # INVENTORY: flake.8.5
      # INVENTORY: check.3.1
      checks.inventory-flake-8-5 =
        assert config.checks ? template;
        assert config.checks.template.name == "check-template-static";
        pkgs.runCommand "check-inventory-flake-8-5"
          {
            nativeBuildInputs = [ config.checks.template ];
          }
          ''
            test -e ${config.checks.template}
            touch $out
          '';
    };
}
