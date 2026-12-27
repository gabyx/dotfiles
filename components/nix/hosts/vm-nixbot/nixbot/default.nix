# Nixbot CI (https://github.com/Mic92/nixbot).
# Builds in the nix-grpc-store daemon (see `../nix-grpc-store`).
# The web frontend is reachable on the host at `http://localhost:8081`
# and over Tailscale Funnel/Serve (see `../tailscale`, `vm-nixbot.publicWebhookOnly`).
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../tailscale/tailnet.nix) tailnet hostName;
  publicKeys = import ../secrets/public-keys.nix;

  # With only the webhook public, the web UI is on port 8443 (tailnet only).
  # Nixbot builds its URLs (OAuth callback, check run links) from `domain`.
  inherit (config.vm-nixbot) publicWebhookOnly;
  host = "${hostName}.${tailnet}";
  domain = if publicWebhookOnly then "${host}:8443" else host;

  # mTLS to the nix-grpc-store daemon.
  caCert = pkgs.writeText "nix-grpc-store-ca.crt" publicKeys.nix-grpc-store-ca-cert;
  clientCert = pkgs.writeText "nix-grpc-store-client.crt" publicKeys.nix-grpc-store-client-cert;

  secret = name: {
    file = ../secrets/${name}.age;
    # Nixbot reads the files over `LoadCredential` as root.
    mode = "0400";
  };
in
{
  imports = [ inputs.vm-nixbot-nixbot.nixosModules.nixbot ];

  age.secrets.nixbot-github-app-key = secret "nixbot-github-app-key";
  age.secrets.nixbot-github-webhook-secret = secret "nixbot-github-webhook-secret";
  age.secrets.nixbot-github-oauth-secret = secret "nixbot-github-oauth-secret";

  # Client key for the nix-grpc-store daemon, read by the `nix` processes of nixbot.
  # `nix-eval-jobs` runs in a bubblewrap sandbox which mounts `/etc/ssl` but not
  # `/run/agenix`, hence the key is copied (not symlinked) into `/etc/ssl`.
  age.secrets.nix-grpc-store-client-key = {
    file = ../secrets/nix-grpc-store-client-key.age;
    path = "/etc/ssl/nix-grpc-store/client.key";
    symlink = false;
    owner = "nixbot";
    mode = "0400";
  };

  services.nixbot = {
    enable = true;
    # URL of the web UI (Tailscale Funnel/Serve): used for the OAuth callback and links.
    inherit domain;
    # Funnel terminates TLS, nginx serves plain HTTP.
    useHTTPS = true;

    admins = [ "github:gabyx" ];
    buildSystems = [ "x86_64-linux" ];

    # Build in the nix-grpc-store daemon.
    # Outputs stay there and are pushed to niks3 by the daemon.
    # The daemon requires mTLS (see `../nix-grpc-store`).
    buildStore.url = lib.concatStrings [
      "grpc://127.0.0.1:50051?system=x86_64-linux"
      "&ca-cert=${caCert}"
      "&client-cert=${clientCert}"
      "&client-key=${config.age.secrets.nix-grpc-store-client-key.path}"
    ];

    # Untrusted PRs must be approved.
    prApproval.enable = true;

    github = {
      enable = true;
      appId = 5968151;
      appSecretKeyFile = config.age.secrets.nixbot-github-app-key.path;
      webhookSecretFile = config.age.secrets.nixbot-github-webhook-secret.path;
      oauthId = "Iv23lipbDiOrJREAdCHQ";
      oauthSecretFile = config.age.secrets.nixbot-github-oauth-secret.path;
      topic = "nixbot-gabyx";
    };
  };

  # The nginx virtual host is named after `domain`, but nginx matches
  # server names without the port.
  services.nginx.virtualHosts.${domain}.serverName = host;

}
