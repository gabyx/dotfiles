# Links the user secrets, which the NixOS agenix module decrypts to
# `/run/agenix/<name>` (`nixos/secrets-user.nix`), into `$HOME`.
# The secrets are listed in `../config/secrets-list.nix`.
# The GnuPG keys are installed in `gpg.nix`.
{
  config,
  lib,
  osConfig,
  ...
}:
let
  secrets = import ../config/secrets-list.nix;
  linkedSecrets = builtins.filter (s: s ? target) secrets;
  secretName = src: "user/" + (lib.removeSuffix ".age" src);
in
{
  imports = [
    ../config/activation-install-terminfo.nix
  ];

  config = lib.mkIf osConfig.settings.secrets.enable {
    # Links `~/<target>` -> Nix store -> `/run/agenix/<name>`.
    home.file = lib.listToAttrs (
      map (s: {
        name = s.target;
        value.source = config.lib.file.mkOutOfStoreSymlink osConfig.age.secrets.${secretName s.src}.path;
      }) linkedSecrets
    );

    # Home Manager creates missing parent directories with mode 0755.
    home.activation.secretDirectories = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
      run install -d -m 0700 \
        "${config.home.homeDirectory}/.ssh" \
        "${config.xdg.configHome}/sops"
    '';
  };
}
