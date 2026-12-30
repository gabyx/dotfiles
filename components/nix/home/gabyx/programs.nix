{
  inputs,
  pkgs,
  pkgsUnstable,
  ...
}:
{
  imports = [
    inputs.direnv-instant.homeModules.direnv-instant
  ];

  programs = {
    direnv-instant.enable = false;

    direnv = {
      enable = true;
      package = pkgs.direnv;
      nix-direnv = {
        enable = true;
        package = pkgs.nix-direnv;
      };
    };

    nushell = {
      enable = true;
      package = pkgsUnstable.nushell;
      plugins = [
        pkgsUnstable.nushellPlugins.formats
      ];

      # Keep the behavior before `home-manager` 26.11 (default is `true` since then).
      loadSessionVariables = false;
    };
  };
}
