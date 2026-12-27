{ ... }:
{
  networking.hostName = "nixos-fam-iso";

  settings = {
    # The host key of this host is no recipient of the secrets.
    secrets.enable = false;
  };
}
