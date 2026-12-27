# Configuration folders in `../config` (without secrets) installed to
# `$XDG_CONFIG_HOME`.
# The folder `../config/git` is used in `git.nix`.
{
  config,
  lib,
  ...
}:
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
    "lf" # `lf/previewer.nix` installs `scripts/previewer.sh`.
    "process-compose" # Process Compose writes its state into the folder.
    "tmux" # `programs.tmux` installs `tmux.conf`.
  ];

  # Each file is copied (not a symlink), because the program rewrites
  # its configuration files. Every activation overwrites the files
  # without a backup. Other files in the folder are not changed.
  copiedFolders = [
    "Bazecor" # Writes `config.json`.
    "btop" # Writes `btop.conf` on exit.
    "claude" # Writes `settings.local.json`, the folder contains its state.
    "copyq" # Writes `copyq.conf` and `copyq-commands.ini`.
    "vlc" # Writes `vlcrc`.
  ];

  # Single files, each one symlink into the Nix store. The folder also
  # contains secrets (see `config-secrets.nix`).
  files = [
    "khal/config"
    "restic/general-excludes.txt"
    "vdirsyncer/config"
  ];

  # Public SSH keys installed to `~/.ssh`.
  sshPublicKeys = [
    "codeberg_ed25519"
    "gabyx_ed25519"
    "gabyx_rsa"
    "github_ed25519"
  ];

  link = recursive: name: {
    inherit name;
    value = {
      source = ../config + "/${name}";
      inherit recursive;
    };
  };

  copy = name: ''
    run mkdir -p "${config.xdg.configHome}/${name}"
    run cp -rT --no-preserve=mode,ownership --remove-destination \
      "${../config + "/${name}"}" "${config.xdg.configHome}/${name}"
  '';
in
{
  imports = [
    ../config/lf/previewer.nix
  ];

  xdg.configFile = lib.listToAttrs (
    (map (link false) folders) ++ (map (link true) recursiveFolders) ++ (map (link false) files)
  );

  home.file = lib.listToAttrs (
    map (k: {
      name = ".ssh/${k}.pub";
      value.source = ../config/ssh + "/${k}.pub";
    }) sshPublicKeys
  );

  home.activation.copyConfigFolders = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    lib.concatMapStrings copy copiedFolders
  );
}
