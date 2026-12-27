# Flake inputs for the `vm-gradient` host.
# Regenerate the `flake.nix` with `just write-flake`.
{
  flake-file.inputs = {
    # Nix CI.
    # Not following `nixpkgs` to use the pre-built packages from its cache.
    vm-gradient-gradient = {
      url = "github:wavelens/gradient/latest";
    };
  };
}
