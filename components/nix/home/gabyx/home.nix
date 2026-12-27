# Use this to configure your home environment (it replaces ~/.config/nixpkgs/home.nix)
# Search for all options using: https://mipmip.github.io/home-manager-option-search
{
  inputs,
  osConfig,
  ...
}:
{
  # You can import other home-manager modules here
  imports = [
    inputs.nix-index-database.homeModules.nix-index

    ./settings.nix
    ./environment.nix
    ./packages.nix
    ./scripts.nix
    ./tmux.nix
    ./shell.nix
    ./config.nix
    ./config-secrets.nix
    ./gpg.nix
    ./git.nix
    ../config/lf/previewer.nix
    ./programs.nix
    ./services.nix

    ./windowing
    ./display.nix

    ./xdg.nix
    ./virtualization.nix
    ./mail.nix

    ./flatpak.nix

    ./music.nix
  ];

  home = rec {
    username = osConfig.settings.user.name;
    homeDirectory = osConfig.settings.user.home;

    # Add support for .local/bin
    sessionPath = [ "${homeDirectory}/.local/bin" ];
  };

  # Enable home-manager and git
  programs.home-manager.enable = true;
  # Nicely reload system units when changing configs
  systemd.user.startServices = "sd-switch";

  # https://nixos.wiki/wiki/FAQ/When_do_I_update_stateVersion
  home.stateVersion = "24.11";
}
