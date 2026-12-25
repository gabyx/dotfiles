# Configuration folders in `./config` (without secrets) installed to
# `$XDG_CONFIG_HOME`.
{ lib, ... }:
let
  # The whole folder is one symlink into the Nix store (read-only).
  folders = [
    "avizo"
    "bluetooth"
    "dive"
    "eza"
    "flashfocus"
    "ghostty"
    "kitty"
    "newsflash"
    "nixpkgs"
    "vimium"
    "zathura"
  ];

  # Each file is one symlink into the Nix store, the folder is a normal
  # directory. Used if the program writes other files into the folder or
  # another Home Manager module also installs files into it.
  recursiveFolders = [
    "ardour9" # Ardour writes its state into the folder.
    "containers" # `virtualization.nix` installs `storage.conf`.
    "direnv" # `programs.direnv` installs `lib/hm-nix-direnv.sh`.
    "dygma" # Bazecor writes `backups`.
    "fontconfig" # `fonts.fontconfig` installs `conf.d/*`.
    "lazygit" # Lazygit writes `state.yml`.
    "process-compose" # Process Compose writes its state into the folder.
  ];

  link = recursive: name: {
    inherit name;
    value = {
      source = ./config + "/${name}";
      inherit recursive;
    };
  };
in
{
  xdg.configFile = lib.listToAttrs ((map (link false) folders) ++ (map (link true) recursiveFolders));
}
