{
  self,
  self',
  inputs,
  inputs',
  config,
  lib,
  pkgs,
  pkgsUnstable,
  system,
  mvs,
  packages,
  ...
}:
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
  ];

  config = {
    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;

    # User profile.
    home-manager.users.${config.settings.user.name} = self.homeModules.${config.settings.user.profile};

    # Root profile.
    home-manager.users.root = lib.mkIf (
      config.settings.root.profile != null
    ) self.homeModules.${config.settings.root.profile};

    home-manager.extraSpecialArgs = {
      inherit
        inputs
        inputs'
        self
        self'
        system
        packages
        pkgs
        pkgsUnstable
        mvs
        ;
    };
    home-manager.backupFileExtension = "backup";
  };
}
