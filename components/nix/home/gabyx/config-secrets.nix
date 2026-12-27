# Links the user secrets, which the NixOS agenix module decrypts to
# `/run/agenix/<name>` (`nixos/secrets-user.nix`), into `$HOME`,
# and installs the plain files which belong to them (public keys, GnuPG).
# The secrets are listed in `./config/secrets-list.nix`.
{
  config,
  lib,
  pkgsUnstable,
  osConfig,
  ...
}:
let
  secrets = import ./config/secrets-list.nix;
  linkedSecrets = builtins.filter (s: s ? target) secrets;
  secretName = s: lib.removeSuffix ".age" s.src;

  # Reference a file in `./config`. The `.age` files are symlinks
  # into the `secrets` submodule.
  configFile = rel: builtins.path { path = ./config + "/${rel}"; };

  gnupgDir = "${config.xdg.configHome}/gnupg";
  gnupgKeys = [
    "gabyx-ed25519-cv25519"
    "gabyx-ethz-ed25519-cv25519"
    "gabyx-rsa4096"
  ];

  sshPublicKeys = [
    "codeberg_ed25519"
    "gabyx_ed25519"
    "gabyx_rsa"
    "github_ed25519"
  ];
in
{
  imports = [
    ./config/activation-install-pgp.nix
    ./config/activation-install-terminfo.nix
  ];

  config = lib.mkMerge [
    {
      xdg.configFile =
        lib.genAttrs
          [
            "khal/config"
            "restic/general-excludes.txt"
            "vdirsyncer/config"
          ]
          (rel: {
            source = ./config + "/${rel}";
          });

      home.file = lib.listToAttrs (
        map (k: {
          name = ".ssh/${k}.pub";
          value.source = ./config/ssh + "/${k}.pub";
        }) sshPublicKeys
      );
    }

    (lib.mkIf osConfig.settings.secrets.enable {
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
        # Do not write the Home Manager `gpg.conf`, it is linked below.
        settings = lib.mkForce { };
      };

      # The private keys stay encrypted (not decrypted by agenix),
      # `activation-install-pgp.nix` decrypts and imports them.
      xdg.configFile = {
        "gnupg/gpg.conf".source = ../../../secrets/config/gnupg/gpg.conf;
      }
      // lib.listToAttrs (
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
            value.source = ./config/gnupg + "/${k}-public.asc";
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
    })
  ];
}
