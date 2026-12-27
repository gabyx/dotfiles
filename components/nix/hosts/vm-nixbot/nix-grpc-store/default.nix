# Nix gRPC store daemon (https://github.com/Mic92/nix-grpc-store).
# Nixbot builds in this store (see `../nixbot`) and the daemon pushes
# the build outputs to niks3 (see `../niks3`).
# Listens only on loopback with mTLS: clients must present a certificate
# signed by the nix-grpc-store CA, only `CN=nixbot` gets a role (`write`).
# The certificates are in `../secrets/public-keys.nix`.
{
  inputs,
  config,
  pkgs,
  system,
  ...
}:
let
  publicKeys = import ../secrets/public-keys.nix;
in
{
  imports = [
    inputs.vm-nixbot-nix-grpc-store.nixosModules.server
    inputs.vm-nixbot-nix-grpc-store.nixosModules.client
  ];

  # Same token file as niks3, but readable by the daemon.
  age.secrets.nix-grpc-store-niks3-token = {
    file = ../secrets/niks3-api-token.age;
    owner = "nix-grpc-daemon";
    mode = "0400";
  };

  age.secrets.nix-grpc-store-server-key = {
    file = ../secrets/nix-grpc-store-server-key.age;
    owner = "nix-grpc-daemon";
    mode = "0400";
  };

  services.nix-grpc-daemon = {
    enable = true;
    listen = "127.0.0.1:50051";

    tls = {
      certFile = pkgs.writeText "nix-grpc-store-server.crt" publicKeys.nix-grpc-store-server-cert;
      keyFile = config.age.secrets.nix-grpc-store-server-key.path;

      # Requires client certificates signed by this CA.
      clientCaFile = pkgs.writeText "nix-grpc-store-ca.crt" publicKeys.nix-grpc-store-ca-cert;
    };

    # Clients matching no rule are denied.
    accessRules = [
      {
        cn = "nixbot";
        role = "write";
      }
    ];

    niks3 = {
      package = inputs.vm-nixbot-niks3.packages.${system}.niks3;
      url = "http://127.0.0.1:5751";
      tokenFile = config.age.secrets.nix-grpc-store-niks3-token.path;
      cacheUrl = "http://127.0.0.1:5751";
      publicKeys = [ publicKeys.niks3-signing-key ];
    };
  };

  # Load the `grpc://` store plugin into Nix (used by nixbot).
  programs.nix-grpc-store.enable = true;
}
