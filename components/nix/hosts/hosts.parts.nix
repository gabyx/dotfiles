{
  self,
  inputs,
  withSystem,
  ...
}:
let

  mkSystem =
    name:
    { system, ... }:
    # Wrap flake-parts arguments into using `withSystem`...
    withSystem system (
      {
        self',
        inputs',
        pkgs,
        pkgsUnstable,
        mvs,
        mkNixOSSystem,
        wrappersLib,
        ...
      }:
      mkNixOSSystem {
        modules = [
          {
            nixpkgs.pkgs = pkgs;
            nixpkgs.hostPlatform = system;
          }
          ./${name}/configuration.nix
        ];

        # Set special arguments to the modules.
        specialArgs = {
          inherit
            system
            inputs
            self
            ;

          # Flake parts inputs (already system scoped).
          inherit inputs';
          inherit self';
          inherit (self') packages;
          inherit pkgsUnstable;
          inherit mvs;
          inherit wrappersLib;
        };
      }
    );

  desktop = mkSystem "desktop" {
    system = "x86_64-linux";
  };
  tuxedo = mkSystem "tuxedo-pulse-14" {
    system = "x86_64-linux";
  };

  desktop-image = mkSystem "desktop-image" {
    system = "x86_64-linux";
  };
  vm-desktop = mkSystem "vm-desktop" {
    system = "x86_64-linux";
  };
  vm-gradient = mkSystem "vm-gradient" {
    system = "x86_64-linux";
  };
  vm-nixbot = mkSystem "vm-nixbot" {
    system = "x86_64-linux";
  };
in
{
  flake.nixosConfigurations = {
    inherit
      desktop
      desktop-image
      tuxedo

      vm-desktop
      vm-gradient
      vm-nixbot
      ;
  };

  perSystem =
    { ... }:
    {
      # Inspect options in: nixosConfigurations.desktop-image.config.system.build.images.iso.passthru.config.isoImage.
      packages.desktop-iso = desktop-image.config.system.build.images.iso;
    };
}
