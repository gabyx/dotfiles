# This file is not part of the NixOS configuration and
# is only used for `agenix -e` and `agenix -r` which encrypt the secrets
# in this folder over `age` with these public keys.
# Usage: `RULES=./agenix-rules.nix agenix -e <rel-path>.age`.
# The secrets deployed by NixOS are listed in `./secrets-list.nix`.
# The passphrase-encrypted `chezmoi/key.age` has no rule.
let
  publicKeys = [
    "age1messaj8qqseag2nuvr5d453qqnkszt3rmwldvpjw8fapd0xfkajs7x6mld" # chezmoi key
    "age1whpvz74mz67p0x86ex6yx88pdz3q7cs4h6mchwqky68axglf354s2atpha" # gabyx-normal-fido2-hmac
    "age1q926ezrgufxzgfaj3v0dzg6tz2u9wprypmz9ukqjea0l0dpxlqzqfp6jmf" # gabyx-s1-fido2-hmac
    "age1unj7ay9ncjlzeqmcrmz8pakawcljtphlppkuhfsafxvxgqaxku4qhmfhej" # gabyx-s2-fido2-hmac
    hostTuxedo
    hostDesktop
  ];

  # Host Keys (Desktop)
  # Private key must be placed manually.
  hostDesktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEpmbTaLprMrAofmt2vmF3qlB0Kah2qLRQKv4zJ+pmS7 nixos@nixos-desktop";

  # Host Keys (Tuxedo)
  # Private key must be placed manually.
  hostTuxedo = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDiYpUkjzmeLpSwKoYaycY8QrFsSzOmQXuLXTVJobBJd nixos@nixos-tuxedo";

  rules = {
    "age/gabyx-normal-fido2-hmac.identity.age" = { inherit publicKeys; };
    "age/gabyx-s1-fido2-hmac.identity.age" = { inherit publicKeys; };
    "age/gabyx-s2-fido2-hmac.identity.age" = { inherit publicKeys; };
    "bitwarden/login.age" = { inherit publicKeys; };
    "element/element-keys-26-10-2026.txt.age" = { inherit publicKeys; };
    "element/element-keys.txt.age" = { inherit publicKeys; };
    "evolution/mail/filters.xml.age" = { inherit publicKeys; };
    "evolution/signatures/b323335702238fb3a40c30e4eb87e9a574fafdd4.age" = { inherit publicKeys; };
    "evolution/sources/041ebe1b57735f0a897c2377a56a011b0cfd44fb.source.age" = { inherit publicKeys; };
    "evolution/sources/0663a9763f00ba9cdad4acf8d73032c58f5291c0.source.age" = { inherit publicKeys; };
    "evolution/sources/0f9b0823dc42b16d3a5d6f97902882e2c7e0b50f.source.age" = { inherit publicKeys; };
    "evolution/sources/1a031d498f3b842f136fb8cb2624275e2e11ffbf.source.age" = { inherit publicKeys; };
    "evolution/sources/283802afa7d6032c0dc75985520cd1d1f4585840.source.age" = { inherit publicKeys; };
    "evolution/sources/418f11aaf2c224e931289b97ea35910fc885abbb.source.age" = { inherit publicKeys; };
    "evolution/sources/7233e6c8a8e232221377e01601eeedce343f5d72.source.age" = { inherit publicKeys; };
    "evolution/sources/b323335702238fb3a40c30e4eb87e9a574fafdd4.source.age" = { inherit publicKeys; };
    "evolution/sources/e9c77ebbce128ddfa96cfc0dd69a14558db7e7ed.source.age" = { inherit publicKeys; };
    "evolution/sources/f22fd06697ff4c9554aaba7d95d963b3d3aee73e.source.age" = { inherit publicKeys; };
    "evolution/sources/f2c04c003f10c085d7506817a7c539eee7b9f9ce.source.age" = { inherit publicKeys; };
    "evolution/sources/f462daead0cf207034f64279f88ef22c69bb809f.source.age" = { inherit publicKeys; };
    "gnupg/gabyx-ed25519-cv25519-private.asc.age" = { inherit publicKeys; };
    "gnupg/gabyx-ed25519-cv25519-private.passphrase.age" = { inherit publicKeys; };
    "gnupg/gabyx-ethz-ed25519-cv25519-private.asc.age" = { inherit publicKeys; };
    "gnupg/gabyx-ethz-ed25519-cv25519-private.passphrase.age" = { inherit publicKeys; };
    "gnupg/gabyx-rsa4096-private.asc.age" = { inherit publicKeys; };
    "gnupg/gabyx-rsa4096-private.passphrase.age" = { inherit publicKeys; };
    "goa-1.0/accounts.conf.age" = { inherit publicKeys; };
    "google-chrome/Default/Bookmarks.age" = { inherit publicKeys; };
    "khal/nextmeeting-conf.json.age" = { inherit publicKeys; };
    "networks/vpn/eth-zurich-vpn.conf.age" = { inherit publicKeys; };
    "nix/nix.conf.age" = { inherit publicKeys; };
    "rbw/config.json.age" = { inherit publicKeys; };
    "restic/backup-pass.age" = { inherit publicKeys; };
    "sops/gravis-infra.agekey.age.age" = { inherit publicKeys; };
    "sops/gravis-infra-pq.agekey.age.age" = { inherit publicKeys; };
    "sops/sdsc-ordes-cloud-infra.agekey.age.age" = { inherit publicKeys; };
    "sops/sdsc-ordes-fega-infra.agekey.age.age" = { inherit publicKeys; };
    "ssh/codeberg_ed25519.age" = { inherit publicKeys; };
    "ssh/config.age" = { inherit publicKeys; };
    "ssh/gabyx_ed25519.age" = { inherit publicKeys; };
    "ssh/gabyx_ed25519_fido2_yubikey.age" = { inherit publicKeys; };
    "ssh/gabyx_ed25519_fido2_yubikey.pub.age" = { inherit publicKeys; };
    "ssh/gabyx_rsa.age" = { inherit publicKeys; };
    "ssh/gabyx_s1_ed25519_fido2_yubikey.age" = { inherit publicKeys; };
    "ssh/gabyx_s1_ed25519_fido2_yubikey.pub.age" = { inherit publicKeys; };
    "ssh/gabyx_s2_ed25519_fido2_yubikey.age" = { inherit publicKeys; };
    "ssh/gabyx_s2_ed25519_fido2_yubikey.pub.age" = { inherit publicKeys; };
    "ssh/github_ed25519.age" = { inherit publicKeys; };
    "tmate/sit-cloud-infra.conf.age" = { inherit publicKeys; };
    "vdirsyncer/google-calendar-client-id.age" = { inherit publicKeys; };
    "vdirsyncer/google-calendar-client-secret.age" = { inherit publicKeys; };
    "vdirsyncer/google-work-calendar-client-id.age" = { inherit publicKeys; };
    "vdirsyncer/google-work-calendar-client-secret.age" = { inherit publicKeys; };
    "vpn/eth-zurich-credentials.age" = { inherit publicKeys; };
    "yubikey/u2f_keys.age" = { inherit publicKeys; };
  };
in
rules
