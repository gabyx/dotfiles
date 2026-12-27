# Install the `wezterm` terminfo entry into `~/.terminfo` (port of the
# chezmoi script `run_once_after_4-install-terminfo.sh`).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  terminfoDir = "${config.home.homeDirectory}/.terminfo";
in
{
  home.activation.installWeztermTerminfo = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -f "${terminfoDir}/w/wezterm" ]; then
      run ${pkgs.ncurses}/bin/tic -x -o "${terminfoDir}" ${../../config/wezterm/wezterm.terminfo}
      verboseEcho "Installed 'wezterm.terminfo' into '${terminfoDir}'."
    fi
  '';
}
