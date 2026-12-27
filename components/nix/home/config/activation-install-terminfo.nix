# Install the `wezterm` terminfo entry into `~/.terminfo`.
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  terminfoDir = "${config.home.homeDirectory}/.terminfo";
  terminfo = "${inputs.wezterm.sourceInfo.outPath}/termwiz/data/wezterm.terminfo";
in
{
  home.activation.installWeztermTerminfo = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -f "${terminfoDir}/w/wezterm" ]; then
      run ${pkgs.ncurses}/bin/tic -x -o "${terminfoDir}" ${terminfo}
      verboseEcho "Installed 'wezterm.terminfo' into '${terminfoDir}'."
    fi
  '';
}
