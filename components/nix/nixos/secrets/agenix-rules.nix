# This file is not part of the NixOS configuration and
# is only used for `agenix -e` which encrypts secrets over `age`
# with these public keys.
# Also the symlinkgs in this folder are not uses directly as
# `agenix` can only read full files.
let
  # Main age key (`home/config/age/main-key.age`).
  mainKey = "age1messaj8qqseag2nuvr5d453qqnkszt3rmwldvpjw8fapd0xfkajs7x6mld";

  # Host Keys (Desktop)
  # Private key must be placed manually.
  hostDesktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEpmbTaLprMrAofmt2vmF3qlB0Kah2qLRQKv4zJ+pmS7 nixos@nixos-desktop";

  # Host Keys (Tuxedo)
  # Private key must be placed manually.
  hostTuxedo = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDiYpUkjzmeLpSwKoYaycY8QrFsSzOmQXuLXTVJobBJd nixos@nixos-tuxedo";

  rules = {
    # Restic backup repository password.
    "backup-password.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];
    # SSH Access to the backup storage.
    "backup-storage-ssh-ed25519.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];
    "backup-storage-ssh-ed25519.pub.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];
    "backup-storage-known-hosts.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];

    # Network Manager Secerets
    "networkmanager-secrets.env.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];

    # Nix Caches
    "ssh-read-nix-cache-swisscustodian.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];

    "nix-cache-conf.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];
    "nix-cache-netrc.age".publicKeys = [
      mainKey
      hostDesktop
      hostTuxedo
    ];
  };
in
rules
