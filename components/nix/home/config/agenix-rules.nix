# This file is not part of the NixOS configuration and
# is only used for `agenix -e` and `agenix -r` which encrypt the secrets
# in this folder over `age` with these public keys.
# Usage: `RULES=./agenix-rules.nix agenix -e <rel-path>.age`.
#
# - The secrets which the NixOS activation decrypts (`./secrets-list.nix`)
#   are encrypted to the user keys and the host keys.
# - All other secrets are encrypted to the user keys only.
#
# The passphrase-encrypted main key `age/main-key.age` has no rule.
let
  # The main age key and the 3 Yubikey `age-plugin-fido2-hmac` identities.
  userKeys = [
    "age1messaj8qqseag2nuvr5d453qqnkszt3rmwldvpjw8fapd0xfkajs7x6mld" # main key (`age/main-key.age`)
    "age1whpvz74mz67p0x86ex6yx88pdz3q7cs4h6mchwqky68axglf354s2atpha" # gabyx-normal-fido2-hmac
    "age1q926ezrgufxzgfaj3v0dzg6tz2u9wprypmz9ukqjea0l0dpxlqzqfp6jmf" # gabyx-s1-fido2-hmac
    "age1unj7ay9ncjlzeqmcrmz8pakawcljtphlppkuhfsafxvxgqaxku4qhmfhej" # gabyx-s2-fido2-hmac
  ];

  # Host Keys (Desktop)
  # Private key must be placed manually.
  hostDesktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEpmbTaLprMrAofmt2vmF3qlB0Kah2qLRQKv4zJ+pmS7 nixos@nixos-desktop";

  # Host Keys (Tuxedo)
  # Private key must be placed manually.
  hostTuxedo = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDiYpUkjzmeLpSwKoYaycY8QrFsSzOmQXuLXTVJobBJd nixos@nixos-tuxedo";

  activationSecrets = map (s: s.src) (import ./secrets-list.nix);

  # Only give the activated secrets the host keys.
  rule = file: {
    name = file;
    value.publicKeys =
      userKeys
      ++ (
        if builtins.elem file activationSecrets then
          [
            hostDesktop
            hostTuxedo
          ]
        else
          [ ]
      );
  };

  files = [
    "age/gabyx-normal-fido2-hmac.identity.age"
    "age/gabyx-s1-fido2-hmac.identity.age"
    "age/gabyx-s2-fido2-hmac.identity.age"
    "bitwarden/login.age"
    "element/element-keys-26-10-2026.txt.age"
    "evolution/mail/filters.xml.age"
    "evolution/signatures/b323335702238fb3a40c30e4eb87e9a574fafdd4.age"
    "evolution/sources/041ebe1b57735f0a897c2377a56a011b0cfd44fb.source.age"
    "evolution/sources/0663a9763f00ba9cdad4acf8d73032c58f5291c0.source.age"
    "evolution/sources/0f9b0823dc42b16d3a5d6f97902882e2c7e0b50f.source.age"
    "evolution/sources/1a031d498f3b842f136fb8cb2624275e2e11ffbf.source.age"
    "evolution/sources/283802afa7d6032c0dc75985520cd1d1f4585840.source.age"
    "evolution/sources/418f11aaf2c224e931289b97ea35910fc885abbb.source.age"
    "evolution/sources/7233e6c8a8e232221377e01601eeedce343f5d72.source.age"
    "evolution/sources/b323335702238fb3a40c30e4eb87e9a574fafdd4.source.age"
    "evolution/sources/e9c77ebbce128ddfa96cfc0dd69a14558db7e7ed.source.age"
    "evolution/sources/f22fd06697ff4c9554aaba7d95d963b3d3aee73e.source.age"
    "evolution/sources/f2c04c003f10c085d7506817a7c539eee7b9f9ce.source.age"
    "evolution/sources/f462daead0cf207034f64279f88ef22c69bb809f.source.age"
    "gnupg/gabyx-ed25519-cv25519-private.asc.age"
    "gnupg/gabyx-ed25519-cv25519-private.passphrase.age"
    "gnupg/gabyx-ethz-ed25519-cv25519-private.asc.age"
    "gnupg/gabyx-ethz-ed25519-cv25519-private.passphrase.age"
    "gnupg/gabyx-rsa4096-private.asc.age"
    "gnupg/gabyx-rsa4096-private.passphrase.age"
    "goa-1.0/accounts.conf.age"
    "google-chrome/Default/Bookmarks.age"
    "khal/nextmeeting-conf.json.age"
    "nix/nix.conf.age"
    "rbw/config.json.age"
    "sops/gravis-infra.agekey.age.age"
    "sops/gravis-infra-pq.agekey.age.age"
    "sops/sdsc-ordes-cloud-infra.agekey.age.age"
    "sops/sdsc-ordes-fega-infra.agekey.age.age"
    "ssh/codeberg_ed25519.age"
    "ssh/config.age"
    "ssh/gabyx_ed25519.age"
    "ssh/gabyx_ed25519_fido2_yubikey.age"
    "ssh/gabyx_ed25519_fido2_yubikey.pub.age"
    "ssh/gabyx_rsa.age"
    "ssh/gabyx_s1_ed25519_fido2_yubikey.age"
    "ssh/gabyx_s1_ed25519_fido2_yubikey.pub.age"
    "ssh/gabyx_s2_ed25519_fido2_yubikey.age"
    "ssh/gabyx_s2_ed25519_fido2_yubikey.pub.age"
    "ssh/github_ed25519.age"
    "vdirsyncer/google-calendar-client-id.age"
    "vdirsyncer/google-calendar-client-secret.age"
    "vdirsyncer/google-work-calendar-client-id.age"
    "vdirsyncer/google-work-calendar-client-secret.age"
    "yubikey/u2f_keys.age"
  ];
in
builtins.listToAttrs (map rule files)
