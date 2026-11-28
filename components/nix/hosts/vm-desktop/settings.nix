{ ... }:
{
  networking.hostName = "vm-desktop";

  settings = {
    secrets.enable = false;

    backup = {
      enable = false;
    };
  };
}
