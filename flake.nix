# DO-NOT-EDIT. This file was auto-generated using github:denful/flake-file.
# Use `just write-flake` to regenerate it.
{
  description = "My NixOS Configurations";

  outputs =
    inputs:
    let
      lib = inputs.nixpkgs.lib;

      tree =
        inputs.import-tree # -
          # (i: i.map (x: lib.info "Importing: ${x}" x))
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
    } tree;

  nixConfig = {
    extra-substituters = [ "https://nix-community.cachix.org" ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
    substituters = [ "https://cache.nixos.org" ];
  };

  inputs = {
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    agent-sandbox.url = "github:archie-judd/agent-sandbox.nix";
    auto-cpufreq = {
      url = "github:AdnanHodzic/auto-cpufreq";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    claude-code.url = "github:sadjow/claude-code-nix?ref=v2.1.289";
    devenv = {
      url = "github:cachix/devenv?ref=v2.1.2";
      inputs.nixpkgs.follows = "nixpkgs-devenv";
    };
    direnv-instant.url = "github:Mic92/direnv-instant";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-file.url = "github:denful/flake-file";
    flake-parts.url = "github:hercules-ci/flake-parts";
    githooks.url = "github:gabyx/githooks?dir=nix";
    hardware.url = "github:NixOS/nixos-hardware";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";
    jail-nix.url = "sourcehut:~alexdavid/jail.nix";
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    multiverse.url = "github:fzakaria/nixpkgs-multiverse";
    musnix = {
      url = "github:musnix/musnix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nix-alien = {
      url = "github:thiagokokada/nix-alien";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.7.0";
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixfmt-rs.url = "github:Mic92/nixfmt-rs";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-devenv.url = "github:cachix/devenv-nixpkgs?ref=ec3063523dcd911aeadb50faa589f237cdab5853";
    nixpkgs-unstable.url = "github:nixos/nixpkgs?rev=fe13242281a67641c0102cdb1087f0ebe586c7df";
    nvim-nightly.url = "github:nix-community/neovim-nightly-overlay";
    nvim-nvf.url = "github:NotAShelf/nvf";
    pedantix = {
      url = "github:swarsel/pedantix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    quitsh = {
      url = "github:gabyx/quitsh?ref=main&dir=tools/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    self = {
      submodules = true;
      lfs = true;
    };
    systems = {
      url = "path:./components/nix/flake/systems.nix";
      flake = false;
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    vm-gradient-gradient.url = "github:wavelens/gradient/latest";
    vm-nixbot-niks3.url = "github:Mic92/niks3";
    vm-nixbot-nix-grpc-store.url = "github:Mic92/nix-grpc-store";
    vm-nixbot-nixbot.url = "github:Mic92/nixbot";
    wezterm = {
      url = "github:wez/wezterm?dir=nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    wrappers.url = "github:lassulus/wrappers";
    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };
}
