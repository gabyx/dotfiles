{
  description = "My NixOS Configurations";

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
  # This gives nicer modularity. All `.mod` files are
  # `flake-parts` files.
  outputs =
    inputs:
    let
      lib = inputs.nixpkgs.lib;

      tree =
        inputs.import-tree # -
          # (i: i.map (x: lib.info "Importing: '${x}'" x))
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

  inputs = {
    self = {
      submodules = true;
      lfs = true; # You need .git as prefix of the Git remote origin.
    };

    import-tree = {
      url = "github:vic/import-tree";
    };

    systems = {
      # Using `nix-systems` flake specification.
      url = "path:./components/nix/flake/systems.nix";
      flake = false;
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
    };

    # Nixpkgs (stuff for the system.)
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    # Nixpkgs (unstable stuff for certain packages.)
    nixpkgs-unstable.url = "github:nixos/nixpkgs?rev=fe13242281a67641c0102cdb1087f0ebe586c7df";
    multiverse.url = "github:fzakaria/nixpkgs-multiverse";

    # Secure Boot for NixOS.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The devenv module to create good development shells.
    # The `nixpkgs-devenv` must be aligned with the pinned version.
    devenv = {
      url = "github:cachix/devenv?ref=v2.1.2";
      inputs.nixpkgs.follows = "nixpkgs-devenv";
    };
    # This is the rolling nixpkgs with what devenv was tested.
    nixpkgs-devenv = {
      url = "github:cachix/devenv-nixpkgs?ref=ec3063523dcd911aeadb50faa589f237cdab5853";
    };

    # Quitsh functionality.
    quitsh = {
      url = "github:gabyx/quitsh?ref=main&dir=tools/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Index the nix-store.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Some Hardware Modules.
    hardware = {
      url = "github:NixOS/nixos-hardware";
    };

    # Home-Manager for NixOS.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nix-Alien
    nix-alien = {
      url = "github:thiagokokada/nix-alien";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Format the repo with nix-treefmt.
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Wrapper executables and other stuff.
    wrappers.url = "github:lassulus/wrappers";

    # Terminal `wezterm` nightly
    wezterm = {
      url = "github:wez/wezterm?dir=nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Githooks.
    githooks = {
      url = "github:gabyx/githooks?dir=nix";
    };

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    claude-code = {
      url = "github:sadjow/claude-code-nix?ref=v2.1.289";
    };
    agent-sandbox = {
      url = "github:archie-judd/agent-sandbox.nix";
    };

    nvim-nvf = {
      url = "github:NotAShelf/nvf";
    };
    # Neovim Nightly.
    nvim-nightly = {
      url = "github:nix-community/neovim-nightly-overlay";
    };

    # Instant direnv loading.
    direnv-instant = {
      url = "github:Mic92/direnv-instant";
    };

    # Music stuff.
    musnix = {
      url = "github:musnix/musnix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Flatpak stuff.
    nix-flatpak = {
      url = "github:gmodena/nix-flatpak/?ref=v0.7.0";
    };

    jail-nix = {
      url = "sourcehut:~alexdavid/jail.nix";
    };

    nixfmt-rs = {
      url = "github:Mic92/nixfmt-rs";
    };
    pedantix = {
      url = "github:swarsel/pedantix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Age Encryption Tool for NixOS.
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Declarative Disk partitioning for VMs.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Nix CI (used in the `vm-gradient` host).
    # Not following `nixpkgs` to use the pre-built packages from its cache.
    gradient = {
      url = "github:wavelens/gradient/latest";
    };

    # Inputs for the `vm-nixbot` host.
    # Not following `nixpkgs` to use the pre-built packages from their caches.
    # Nix CI (successor of buildbot-nix).
    nixbot = {
      url = "github:Mic92/nixbot";
    };
    # S3-backed Nix binary cache.
    niks3 = {
      url = "github:Mic92/niks3";
    };
    # gRPC Nix store daemon (remote builder for nixbot).
    nix-grpc-store = {
      url = "github:Mic92/nix-grpc-store";
    };

    # Tool to regulate CPU power.
    auto-cpufreq = {
      url = "github:AdnanHodzic/auto-cpufreq";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };
}
