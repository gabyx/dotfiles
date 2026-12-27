# GnuPG with the home directory `~/.config/gnupg`.
# Home Manager links the PGP keys into the home directory,
# `gabyx gnupg install` imports them into the keyring.
{
  config,
  lib,
  pkgsUnstable,
  osConfig,
  ...
}:
let
  gnupgDir = "${config.xdg.configHome}/gnupg";
  gnupgKeys = [
    "gabyx-ed25519-cv25519"
    "gabyx-ethz-ed25519-cv25519"
    "gabyx-rsa4096"
  ];

  # Reference a file in `../config`. The `.age` files are symlinks
  # into the `secrets` submodule.
  configFile = rel: builtins.path { path = ../config + "/${rel}"; };
in
{
  config = lib.mkMerge [
    {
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

      xdg.configFile = lib.listToAttrs (
        map (k: {
          name = "gnupg/${k}-public.asc";
          value.source = ../config/gnupg + "/${k}-public.asc";
        }) gnupgKeys
      );

      # Home Manager creates missing parent directories with mode 0755.
      home.activation.gnupgDirectory = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
        run install -d -m 0700 "${gnupgDir}"
      '';
    }

    # The private keys stay encrypted (not decrypted by agenix),
    # `gabyx gnupg install` decrypts and imports them.
    (lib.mkIf osConfig.settings.secrets.enable {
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
        ]) gnupgKeys
      );
    })
  ];
}
