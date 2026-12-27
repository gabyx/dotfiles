# Install the PGP keys in `~/.config/gnupg` (`config-secrets.nix`) into the
# GnuPG home directory (port of the chezmoi script
# `run_once_after_1-install-pgp-keys.sh`).
#
# The private keys and passphrases are not decrypted by agenix. The script
# decrypts them with the chezmoi age key (`gabyx secret get`, interactive:
# Bitwarden and/or Yubikey). Therefore the activation runs the script only
# in a terminal and only once per script version (like chezmoi `run_once_`).
# Otherwise run `install-pgp-keys` by hand.
{
  self,
  config,
  lib,
  pkgsUnstable,
  system,
  osConfig,
  ...
}:
let
  gnupgDir = "${config.xdg.configHome}/gnupg";
  stateFile = "${config.xdg.stateHome}/install-pgp-keys/installed";
  keyCachePrefix = "${config.xdg.stateHome}/install-pgp-keys/chezmoi-key";

  core = pkgsUnstable.writeShellApplication {
    name = "install-pgp-keys-core";

    runtimeInputs = [
      pkgsUnstable.age
      pkgsUnstable.age-plugin-fido2-hmac
      pkgsUnstable.bitwarden-cli
      pkgsUnstable.coreutils
      pkgsUnstable.findutils
      pkgsUnstable.gawk
      pkgsUnstable.gnugrep
      pkgsUnstable.gnupg
      pkgsUnstable.yubikey-manager
      self.packages.${system}.gabyx-cli
    ];

    text = ''
      export GNUPGHOME="${gnupgDir}"

      # Get the chezmoi age key to decrypt the private keys.
      key_file=$(mktemp)
      trap 'rm -f "$key_file"' EXIT
      gabyx secret get \
          --bw-id "3cc1b9eb-2504-4cec-8dda-b17501145099" \
          --bw-field "login.password" \
          --yubikey "''${YUBIKEY_NAME:-normal}" \
          --prompt "Chezmoi encryption age identity: " \
          --file "${keyCachePrefix}" >"$key_file"

      function decrypt() {
          age -d -i "$key_file" "$1"
      }

      # Collect all GPG keys deployed on the system.
      readarray -t private_files < <(find -L "$GNUPGHOME" -maxdepth 1 -type f -name "*-private.asc.age")

      trusted_keys=(
          90AECCB97AD34CE43AED9402E969172AB0757EB8
          F24F52A877FC8A640A836E1DF9E3B0FF9D4E7A81
          C2F8DE28F8AB11118966910837A5F59C07097058
      )

      for private_file in "''${private_files[@]}"; do
          echo
          echo "Install Private PGP key: '$private_file' ..."

          public_file="''${private_file%%-private.asc.age}-public.asc"
          passphrase_file="''${private_file%%.asc.age}.passphrase.age"
          echo "Use passphrase file '$passphrase_file'"

          passphrase=$(decrypt "$passphrase_file")

          # Import private key.
          gpg --import \
              --passphrase-file <(echo "$passphrase") \
              --pinentry-mode loopback --armor \
              <(decrypt "$private_file") || {
              echo "WARNING: Import of PGP file '$private_file' failed." >&2
              exit 1
          }

          # Import public key.
          echo "Install Public PGP key: '$public_file' ..."
          gpg --import \
              --pinentry-mode loopback --armor \
              "$public_file" || {
              echo "WARNING: Import of PGP file '$public_file' failed." >&2
              exit 1
          }

          # Trust all imported keys with trust level 5.
          trusted_re="$(printf "%s|" "''${trusted_keys[@]}")"
          trusted_re="''${trusted_re%|}"
          echo "Setting trust level for know keys."
          gpg --list-keys --fingerprint | grep pub -A 1 | grep -Ev "pub|--" | tr -d ' ' | grep -E "$trusted_re" |
              awk 'BEGIN { FS = "\n" } ; { print $1":5:" } ' |
              gpg --import-ownertrust
      done

      echo "Successfully installed all GPG keys."
      echo
    '';
  };

  # Records the store path of `core` after a successful run.
  installPgpKeys = pkgsUnstable.writeShellApplication {
    name = "install-pgp-keys";
    runtimeInputs = [ pkgsUnstable.coreutils ];
    text = ''
      ${lib.getExe core}
      mkdir -p "$(dirname "${stateFile}")"
      echo "${core}" >"${stateFile}"
    '';
  };
in
{
  config = lib.mkIf osConfig.settings.secrets.enable {
    home.packages = [ installPgpKeys ];

    home.activation.installPgpKeys = lib.hm.dag.entryAfter [ "writeBoundary" "createGpgHomedir" ] ''
      if [ "$(cat "${stateFile}" 2>/dev/null || true)" != "${core}" ]; then
        if [ -t 0 ]; then
          run ${lib.getExe installPgpKeys}
        else
          warnEcho "PGP keys not installed (no terminal). Run 'install-pgp-keys' by hand."
        fi
      fi
    '';
  };
}
