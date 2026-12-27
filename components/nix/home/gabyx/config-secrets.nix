# Links the user secrets, which the NixOS agenix module decrypts to
# `/run/agenix/<name>` (`nixos/secrets-user.nix`), into `$HOME`
# and installs the GnuPG files.
# The secrets are listed in `../config/secrets-list.nix`.
{
  config,
  lib,
  pkgsUnstable,
  osConfig,
  ...
}:
let
  secrets = import ../config/secrets-list.nix;
  linkedSecrets = builtins.filter (s: s ? target) secrets;
  secretName = s: lib.removeSuffix ".age" s.src;

  # Reference a file in `../config`. The `.age` files are symlinks
  # into the `secrets` submodule.
  configFile = rel: builtins.path { path = ../config + "/${rel}"; };

  gnupgDir = "${config.xdg.configHome}/gnupg";
  gnupgKeys = [
    "gabyx-ed25519-cv25519"
    "gabyx-ethz-ed25519-cv25519"
    "gabyx-rsa4096"
  ];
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
        value.source = config.lib.file.mkOutOfStoreSymlink osConfig.age.secrets.${secretName s}.path;
      }) linkedSecrets
    );

    # The GnuPG home directory is `~/.config/gnupg`.
    programs.gpg = {
      enable = true;
      package = pkgsUnstable.gnupg;
      homedir = gnupgDir;
      # The whole `gpg.conf` (`mkForce` removes the Home Manager defaults).
      settings = lib.mkForce {
        keyserver = "hkps://keys.openpgp.org";
        default-key = "F24F52A877FC8A640A836E1DF9E3B0FF9D4E7A81"; # GPG key fingerprint (public). gitleaks:allow
      };
    };

    # The private keys stay encrypted (not decrypted by agenix),
    # `gabyx gnupg install` decrypts and imports them.
    xdg.configFile = lib.listToAttrs (
      lib.concatMap (k: [
        {
          name = "gnupg/${k}-private.asc.age";
          value.source = configFile "gnupg/${k}-private.asc.age";
        }
        {
          name = "gnupg/${k}-private.passphrase.age";
          value.source = configFile "gnupg/${k}-private.passphrase.age";
        }
        {
          name = "gnupg/${k}-public.asc";
          value.source = ../config/gnupg + "/${k}-public.asc";
        }
      ]) gnupgKeys
    );

    # Home Manager creates missing parent directories with mode 0755.
    home.activation.secretDirectories = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
      run install -d -m 0700 \
        "${config.home.homeDirectory}/.ssh" \
        "${config.xdg.configHome}/sops" \
        "${gnupgDir}"
    '';
  };
}
