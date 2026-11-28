{ config, modulesPath, ... }:
let
  memSize = 16000;
in
{
  imports = [
    (modulesPath + "/virtualisation/qemu-vm.nix")
  ];

  # Open the forwarded ports only on the QEMU network interface `eth0`.
  # The host reaches them over the port forwards below,
  # the tailnet (`tailscale0`) does not reach them.
  networking.firewall.interfaces.eth0.allowedTCPPorts = map (
    f: f.guest.port
  ) config.virtualisation.forwardPorts;

  # services.qemuGuest.enable = true;

  # Log in as `nixos` on the console without a password.
  services.getty.autologinUser = "root";

  disko.memSize = memSize;

  virtualisation = {
    cores = 16;
    memorySize = memSize;

    # No display window: boot log and console on the terminal (serial).
    # Quit QEMU with `Ctrl+a x`.
    graphics = false;

    # Keep builds inside the VM on the disk and not in RAM.
    writableStoreUseTmpfs = false;

    forwardPorts = [
      # Nixbot web frontend (nginx).
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 8081;
        guest.port = 80;
      }
      # SSH.
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 60023;
        guest.port = 22;
      }
      # Niks3 server and binary cache (read proxy).
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 5751;
        guest.port = 5751;
      }
      # Rustfs console.
      {
        from = "host";
        host.address = "127.0.0.1";
        host.port = 9001;
        guest.port = 9001;
      }
    ];
  };
}
