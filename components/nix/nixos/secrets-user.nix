# Decrypt the user secrets in `home/config/secrets-list.nix`
# to `/run/agenix/<name>` (owner: the main user).
# The NixOS agenix module decrypts with the host key (root only), therefore
# the agenix Home Manager module cannot be used.
# Home Manager links the files into `$HOME` (`home/gabyx/config-secrets.nix`).
{ config, lib, ... }:
let
  user = config.settings.user.name;
  configDir = ../home/config;
  secrets = import (configDir + "/secrets-list.nix");
in
{
  config =
    lib.mkIf (config.settings.secrets.enable && lib.hasPrefix "home-gabyx" config.settings.user.profile)
      {
        age.secrets = lib.listToAttrs (
          map (s: {
            name = "user/" + (lib.removeSuffix ".age" s.src);
            value = {
              file = builtins.path { path = configDir + "/${s.src}"; };

              owner = user;
              group = config.users.users.${user}.group;
              inherit (s) mode;
            };
          }) secrets
        );
      };
}
