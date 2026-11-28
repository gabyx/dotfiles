# Script to generate and encrypt all secrets of the `vm-nixbot` host.
# The recipients of each secret are read from `./agenix-rules.nix`.
# Plaintext values are piped into `age` and are not written to disk.
# Public keys and certificates are written to `./public-keys.nix`.
#
# Usage:
#   nix run .#vm-nixbot-generate-secrets -- --help
#   nix run .#vm-nixbot-generate-secrets -- --force \
#     --github-app-key ~/Downloads/app.private-key.pem --github-oauth-secret \
#     --tailscale-auth-key
{ lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      packages.vm-nixbot-generate-secrets =
        pkgs.writers.writeNuBin "vm-nixbot-generate-secrets"
          {
            # `nix` is taken from the caller's `PATH`.
            makeWrapperArgs = [
              "--prefix"
              "PATH"
              ":"
              (lib.makeBinPath [
                pkgs.age
                pkgs.openssl
                pkgs.gitMinimal
              ])
            ];
          }
          # Nu
          ''
            # Return `true` if `<name>.age` should be written.
            def should-write [dir: string, name: string, force: bool]: nothing -> bool {
              let file = $dir | path join $"($name).age"
              if ($file | path exists) and not $force {
                print -e $"Skip '($name).age': it exists, use '--force' to overwrite."
                return false
              }
              true
            }

            # Encrypt the input to `<name>.age` for the recipients in `agenix-rules.nix`.
            def encrypt [dir: string, rules: list, name: string]: string -> nothing {
              let value = $in
              let rule = $rules | where name == $"($name).age"
              if ($rule | is-empty) {
                error make { msg: $"No rule for '($name).age' in 'agenix-rules.nix'." }
              }
              let recipients = $rule | first | get keys | each {|k| [ "-r" $k ] } | flatten

              $value | ^age ...$recipients -o ($dir | path join $"($name).age")
              print -e $"Wrote '($name).age'."
            }

            # Generate a random hex string with `bytes` random bytes.
            def random-hex [bytes: int]: nothing -> string {
              ^openssl rand -hex $bytes | str trim
            }

            # Read `public-keys.nix` as a record.
            # Needed to keep the entries of secrets which are not regenerated.
            def load-public-keys [dir: string]: nothing -> record {
              let file = $dir | path join "public-keys.nix"
              if not ($file | path exists) { return {} }
              ^nix eval --json --file $file | from json
            }

            # Convert a single-line string (or `null`) to a Nix string.
            def to-nix-string []: any -> string {
              if $in == null { "null" } else { $in | to json }
            }

            # Convert a multi-line string (or `null`) to an indented Nix string.
            def to-nix-lines [indent: string]: any -> string {
              if $in == null { return "null" }
              let quotes = "'" + "'"
              let body = $in | str trim | lines | each {|l| $"($indent)  ($l)" } | str join "\n"
              [ $quotes $body $"($indent)($quotes)" ] | str join "\n"
            }

            # Write `keys` to `public-keys.nix`.
            def save-public-keys [dir: string, keys: record] {
              let file = $dir | path join "public-keys.nix"
              let niks3 = $keys | get -o "niks3-signing-key" | to-nix-string
              let ca = $keys | get -o "nix-grpc-store-ca-cert" | to-nix-lines "  "
              let server = $keys | get -o "nix-grpc-store-server-cert" | to-nix-lines "  "
              let client = $keys | get -o "nix-grpc-store-client-cert" | to-nix-lines "  "

              [
                "# Public keys of the services of the `vm-nixbot` host."
                "# Read by the service modules."
                "# This file is written by `nix run .#vm-nixbot-generate-secrets`."
                "{"
                "  # Niks3 cache signing key: the public key of `./niks3-signing-key.age`."
                $"  niks3-signing-key = ($niks3);"
                ""
                "  # Nix-grpc-store mTLS: CA certificate which signed the server and client certificates."
                $"  nix-grpc-store-ca-cert = ($ca);"
                ""
                "  # Nix-grpc-store mTLS: server certificate (CN=nix-grpc-daemon, SAN 127.0.0.1)"
                "  # of `./nix-grpc-store-server-key.age`."
                $"  nix-grpc-store-server-cert = ($server);"
                ""
                "  # Nix-grpc-store mTLS: client certificate (CN=nixbot) of `./nix-grpc-store-client-key.age`."
                $"  nix-grpc-store-client-cert = ($client);"
                "}"
                ""
              ]
              | str join "\n"
              | save --force $file
            }

            # Generate a CA, a server and a client certificate for nix-grpc-store mTLS.
            # The keys are encrypted, the certificates are returned.
            # The CA key is discarded: all three are always generated together.
            def generate-tls [dir: string, rules: list]: nothing -> record {
              let tmp = mktemp --directory --tmpdir-path ($env.XDG_RUNTIME_DIR? | default "/tmp")
              let ec = [ "-newkey" "ec" "-pkeyopt" "ec_paramgen_curve:prime256v1" "-noenc" "-days" "3650" ]
              let leaf = [
                "-CA" $"($tmp)/ca.crt" "-CAkey" $"($tmp)/ca.key"
                "-addext" "basicConstraints=critical,CA:FALSE"
                "-addext" "keyUsage=critical,digitalSignature"
              ]

              try {
                (^openssl req -x509 ...$ec
                  -keyout $"($tmp)/ca.key" -out $"($tmp)/ca.crt"
                  -subj "/CN=nix-grpc-store CA"
                  -addext "basicConstraints=critical,CA:TRUE"
                  -addext "keyUsage=critical,keyCertSign,cRLSign")

                (^openssl req -x509 ...$ec ...$leaf
                  -keyout $"($tmp)/server.key" -out $"($tmp)/server.crt"
                  -subj "/CN=nix-grpc-daemon"
                  -addext "extendedKeyUsage=serverAuth"
                  -addext "subjectAltName=IP:127.0.0.1,DNS:localhost")

                (^openssl req -x509 ...$ec ...$leaf
                  -keyout $"($tmp)/client.key" -out $"($tmp)/client.crt"
                  -subj "/CN=nixbot"
                  -addext "extendedKeyUsage=clientAuth")

                open --raw $"($tmp)/server.key" | encrypt $dir $rules "nix-grpc-store-server-key"
                open --raw $"($tmp)/client.key" | encrypt $dir $rules "nix-grpc-store-client-key"

                let certs = {
                  "nix-grpc-store-ca-cert": (open --raw $"($tmp)/ca.crt")
                  "nix-grpc-store-server-cert": (open --raw $"($tmp)/server.crt")
                  "nix-grpc-store-client-cert": (open --raw $"($tmp)/client.crt")
                }
                rm --recursive --permanent $tmp
                $certs
              } catch {|e|
                rm --recursive --permanent $tmp
                error make { msg: $"Generating the nix-grpc-store certificates failed: ($e.msg)" }
              }
            }

            # Generate and encrypt all secrets of the `vm-nixbot` host.
            def main [
              --dir: path # Secrets directory (default: `components/nix/hosts/vm-nixbot/secrets` in the Git repository).
              --force # Overwrite existing `.age` files.
              --github-app-key: path # GitHub App private key (`.pem`) downloaded from GitHub.
              --github-oauth-secret # Prompt for the GitHub App client secret.
              --tailscale-auth-key # Prompt for the Tailscale auth key.
            ] {
              let dir = if $dir == null {
                ^git rev-parse --show-toplevel | str trim | path join "components/nix/hosts/vm-nixbot/secrets"
              } else {
                $dir | path expand
              }

              # List of `{ name: "<name>.age", keys: [ ... ] }`.
              let rules = (
                ^nix eval --json
                  --file ($dir | path join "agenix-rules.nix")
                  --apply "r: builtins.attrValues (builtins.mapAttrs (n: v: { name = n; keys = v.publicKeys; }) r)"
                | from json
              )

              # Rustfs S3 credentials (also used by niks3).
              if (should-write $dir "rustfs-access-key" $force) {
                random-hex 10 | encrypt $dir $rules "rustfs-access-key"
              }
              if (should-write $dir "rustfs-secret-key" $force) {
                random-hex 32 | encrypt $dir $rules "rustfs-secret-key"
              }

              # Niks3 API token (also used by nix-grpc-store), at least 36 characters.
              if (should-write $dir "niks3-api-token" $force) {
                random-hex 32 | encrypt $dir $rules "niks3-api-token"
              }

              # Public keys, updated below and written to `public-keys.nix` at the end.
              mut keys = load-public-keys $dir

              # Niks3 signing key.
              if (should-write $dir "niks3-signing-key" $force) {
                let key = ^nix key generate-secret --key-name niks3-vm | str trim
                let pub = $key | ^nix key convert-secret-to-public | str trim
                $key | encrypt $dir $rules "niks3-signing-key"
                $keys = $keys | upsert "niks3-signing-key" $pub
              }

              # Nix-grpc-store mTLS keys and certificates (always generated together).
              let tls_names = [ "nix-grpc-store-server-key" "nix-grpc-store-client-key" ]
              let tls_missing = $tls_names | any {|n| not ($dir | path join $"($n).age" | path exists) }
              if $force or $tls_missing {
                $keys = $keys | merge (generate-tls $dir $rules)
              } else {
                print -e "Skip 'nix-grpc-store-{server,client}-key.age': they exist, use '--force' to overwrite."
              }

              save-public-keys $dir $keys
              print -e "Wrote 'public-keys.nix'."

              # Nixbot GitHub webhook secret. Must also be entered in the GitHub App settings.
              if (should-write $dir "nixbot-github-webhook-secret" $force) {
                let secret = random-hex 32
                $secret | encrypt $dir $rules "nixbot-github-webhook-secret"
                print -e $"Enter this webhook secret in the GitHub App settings: ($secret)"
              }

              # Nixbot GitHub App private key (from GitHub).
              if $github_app_key == null {
                print -e "Skip 'nixbot-github-app-key.age': no '--github-app-key' given."
              } else if (should-write $dir "nixbot-github-app-key" $force) {
                open --raw ($github_app_key | path expand) | encrypt $dir $rules "nixbot-github-app-key"
              }

              # Nixbot GitHub App client secret (from GitHub).
              if not $github_oauth_secret {
                print -e "Skip 'nixbot-github-oauth-secret.age': no '--github-oauth-secret' given."
              } else if (should-write $dir "nixbot-github-oauth-secret" $force) {
                input --suppress-output "GitHub App client secret: "
                | str trim
                | encrypt $dir $rules "nixbot-github-oauth-secret"
              }

              # Tailscale auth key (from the Tailscale admin console).
              if not $tailscale_auth_key {
                print -e "Skip 'tailscale-auth-key.age': no '--tailscale-auth-key' given."
              } else if (should-write $dir "tailscale-auth-key" $force) {
                input --suppress-output "Tailscale auth key: "
                | str trim
                | encrypt $dir $rules "tailscale-auth-key"
              }
            }
          '';
    };
}
