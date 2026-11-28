{
  inputs,
  ...
}:
{
  imports = [
    inputs.self.nixosModules.home-manager
    inputs.self.nixosModules.secrets
    inputs.self.nixosModules.settings
    inputs.self.nixosModules.size-reduction
    inputs.self.nixosModules.system
    inputs.self.nixosModules.time
    inputs.self.nixosModules.user

    ../vm-desktop/boot.nix
    ./qemu.nix
    ./disko.nix

    ./secrets.nix
    ./settings.nix

    # Services (data flow: nixbot -> nix-grpc-store -> niks3 -> rustfs).
    ./rustfs
    ./niks3
    ./nix-grpc-store
    ./nixbot

    # Public access for the GitHub webhooks.
    ./tailscale

    ./openssh
  ];

  programs.zsh.enable = true;

  system.stateVersion = "26.11";
  # ===========================================================================
}
