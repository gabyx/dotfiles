{ config, ... }: {
  services.openssh = {
    enable = true;

    # Port 22 is opened only on `eth0` (see `../qemu.nix`).
    openFirewall = false;
    settings = {
      PermitRootLogin = "no";
      AllowUsers = [ config.settings.user.name ];
      PasswordAuthentication = false;
    };
  };
}
