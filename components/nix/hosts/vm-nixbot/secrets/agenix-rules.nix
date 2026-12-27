# This file is not part of the NixOS configuration and
# is only used for `agenix -e` which encrypts secrets over `age`
# with these public keys.
# Usage: `RULES=./agenix-rules.nix agenix -e <name>.age`.
let
  # Main age key (`home/config/age/main-key.age`).
  mainKey = "age1messaj8qqseag2nuvr5d453qqnkszt3rmwldvpjw8fapd0xfkajs7x6mld";

  # Host Key (VM `vm-nixbot`)
  # Placeholder: replace `null` with the content of `/etc/ssh/ssh_host_ed25519_key.pub`
  # after the first boot of the VM and re-encrypt all secrets with `agenix -r`.
  hostvm-nixbot = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDlZ0UNSp5UYgp4lHdhN4LQRbvrcpsypyPKIqVLtcoSe";

  publicKeys = builtins.filter (k: k != null) [
    mainKey
    hostvm-nixbot
  ];

  rules = {
    # Nixbot: GitHub App private key, webhook secret and OAuth client secret.
    "nixbot-github-app-key.age" = { inherit publicKeys; };
    "nixbot-github-webhook-secret.age" = { inherit publicKeys; };
    "nixbot-github-oauth-secret.age" = { inherit publicKeys; };

    # Rustfs: S3 credentials (also used by niks3).
    "rustfs-access-key.age" = { inherit publicKeys; };
    "rustfs-secret-key.age" = { inherit publicKeys; };

    # Niks3: API token (also used by nix-grpc-store) and cache signing key.
    "niks3-api-token.age" = { inherit publicKeys; };
    "niks3-signing-key.age" = { inherit publicKeys; };

    # Nix-grpc-store: mTLS keys of the daemon (server) and of nixbot (client).
    "nix-grpc-store-server-key.age" = { inherit publicKeys; };
    "nix-grpc-store-client-key.age" = { inherit publicKeys; };

    # Tailscale: auth key to join the tailnet.
    "tailscale-auth-key.age" = { inherit publicKeys; };
  };
in
rules
