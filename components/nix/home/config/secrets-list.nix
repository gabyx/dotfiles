# The user secrets which the NixOS agenix module decrypts to
# `/run/agenix/<name>` (`nixos/secrets-user.nix`) and Home Manager links
# into `$HOME` (`home/gabyx/secrets-user.nix`).
#
# - `src`: the symlink to the age file, relative to this folder.
#   The secret name is `src` without the suffix `.age`.
# - `target`: the link relative to `$HOME`. No `target` means
#   no link (see `gabyx secret apply-evolution`).
# - `mode`: the file mode (the chezmoi attributes before:
#   `private_` -> 0600, `private_readonly_` -> 0400,
#   `private_readonly_executable_` -> 0500, none -> 0644).
let
  evolutionSources = [
    "041ebe1b57735f0a897c2377a56a011b0cfd44fb"
    "0663a9763f00ba9cdad4acf8d73032c58f5291c0"
    "0f9b0823dc42b16d3a5d6f97902882e2c7e0b50f"
    "1a031d498f3b842f136fb8cb2624275e2e11ffbf"
    "283802afa7d6032c0dc75985520cd1d1f4585840"
    "418f11aaf2c224e931289b97ea35910fc885abbb"
    "7233e6c8a8e232221377e01601eeedce343f5d72"
    "b323335702238fb3a40c30e4eb87e9a574fafdd4"
    "e9c77ebbce128ddfa96cfc0dd69a14558db7e7ed"
    "f22fd06697ff4c9554aaba7d95d963b3d3aee73e"
    "f2c04c003f10c085d7506817a7c539eee7b9f9ce"
    "f462daead0cf207034f64279f88ef22c69bb809f"
  ];

  # A secret `<src without .age>`.
  secretName = src: builtins.substring 0 (builtins.stringLength src - 4) src;

  config = src: mode: {
    inherit src mode;
    target = ".config/${secretName src}";
  };

  # A secret linked to `~/.ssh/<name>`.
  ssh = src: mode: {
    inherit src mode;
    target = "./${secretName src}";
  };
in
[
  (config "age/gabyx-normal-fido2-hmac.identity.age" "0600")
  (config "age/gabyx-s1-fido2-hmac.identity.age" "0600")
  (config "age/gabyx-s2-fido2-hmac.identity.age" "0600")

  (config "bitwarden/login.age" "0644")

  (config "khal/nextmeeting-conf.json.age" "0644")

  (config "nix/nix.conf.age" "0600")

  (config "sops/sdsc-ordes-fega-infra.agekey.age.age" "0400")
  (config "sops/sdsc-ordes-cloud-infra.agekey.age.age" "0644")
  (config "sops/gravis-infra.agekey.age.age" "0644")
  (config "sops/gravis-infra-pq.agekey.age.age" "0644")

  (config "rbw/config.json.age" "0644")

  (config "vdirsyncer/google-calendar-client-id.age" "0600")
  (config "vdirsyncer/google-calendar-client-secret.age" "0600")
  (config "vdirsyncer/google-work-calendar-client-id.age" "0600")
  (config "vdirsyncer/google-work-calendar-client-secret.age" "0600")

  (config "yubikey/u2f_keys.age" "0400")

  (ssh "ssh/config.age" "0600")
  (ssh "ssh/gabyx_ed25519_fido2_yubikey.age" "0500")
  (ssh "ssh/gabyx_ed25519_fido2_yubikey.pub.age" "0500")
  (ssh "ssh/gabyx_s1_ed25519_fido2_yubikey.age" "0500")
  (ssh "ssh/gabyx_s1_ed25519_fido2_yubikey.pub.age" "0500")
  (ssh "ssh/gabyx_s2_ed25519_fido2_yubikey.age" "0500")
  (ssh "ssh/gabyx_s2_ed25519_fido2_yubikey.pub.age" "0500")

  # Evolution and GNOME Online Accounts: no link, because the programs
  # rewrite these files. Copied with `gabyx secret apply-evolution`.
  {
    src = "evolution/mail/filters.xml.age";
    mode = "0600";
  }
  {
    src = "evolution/signatures/b323335702238fb3a40c30e4eb87e9a574fafdd4.age";
    mode = "0644";
  }
  {
    src = "goa-1.0/accounts.conf.age";
    mode = "0644";
  }
]
++ map (hash: {
  src = "evolution/sources/${hash}.source.age";
  mode = "0600";
}) evolutionSources
