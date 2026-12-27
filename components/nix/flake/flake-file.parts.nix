# Generates the `flake.nix` from the `flake-file` options.
# Regenerate with `just write-flake`.
# All inputs are defined in `flake-inputs.parts.nix` files.
{ inputs, ... }:
{
  imports = [ inputs.flake-file.flakeModules.default ];

  flake-file = {
    description = "My NixOS Configurations";

    do-not-edit = ''
      # DO-NOT-EDIT. This file was auto-generated using github:denful/flake-file.
      # Use `just write-flake` to regenerate it.
    '';

    # Format with the same `nixfmt` as `treefmt` does.
    formatter = pkgs: inputs.nixfmt-rs.packages.${pkgs.stdenv.hostPlatform.system}.default;

    nixConfig = {
      substituters = [
        "https://cache.nixos.org"
      ];
      extra-substituters = [
        "https://nix-community.cachix.org"
      ];
      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };

    # We use flake-parts to assemble all flake outputs.
    # All `*.parts.*` files are `flake-parts` modules.
    outputs =
      # Nix
      ''
        inputs:
        let
          lib = inputs.nixpkgs.lib;

          tree =
            inputs.import-tree # -
              # (i: i.map (x: lib.info "Importing: ''${x}" x))
              (i: i.filter (lib.hasInfix ".parts."))
              (
                i:
                i [
                  ./.
                ]
              );
        in
        inputs.flake-parts.lib.mkFlake {
          inherit inputs;
        } tree
      '';

    inputs = {
      flake-file = {
        url = "github:denful/flake-file";
      };
    };
  };
}
