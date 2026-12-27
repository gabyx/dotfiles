# Flake inputs for the `vm-nixbot` host.
# Regenerate the `flake.nix` with `just write-flake`.
# Not following `nixpkgs` to use the pre-built packages from their caches.
{
  flake-file.inputs = {
    # Nix CI (successor of buildbot-nix).
    vm-nixbot-nixbot = {
      url = "github:Mic92/nixbot";
    };
    # S3-backed Nix binary cache.
    vm-nixbot-niks3 = {
      url = "github:Mic92/niks3";
    };
    # gRPC Nix store daemon (remote builder for nixbot).
    vm-nixbot-nix-grpc-store = {
      url = "github:Mic92/nix-grpc-store";
    };
  };
}
