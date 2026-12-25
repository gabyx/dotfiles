# Zsh plugins, pinned to a commit and fetched into the Nix store.
# NOTE: This is important to mitigate supply chain attacks.
#
# Update a plugin: change `rev`, set `hash = ""`, build, and copy the hash from
# the error message.
#
# `init` loads the plugins in the order of `plugins` with the same lines as
# antidote: add the directory to `fpath`, then `source` the file
# (`zsh-defer source` with `defer = true`).
{ lib, fetchFromGitHub }:
let
  gh =
    owner: repo: rev: hash:
    fetchFromGitHub {
      inherit
        owner
        repo
        rev
        hash
        ;
    };

  src = {
    zsh-defer =
      gh "romkatv" "zsh-defer" "53a26e287fbbe2dcebb3aa1801546c6de32416fa"
        "sha256-MFlvAnPCknSgkW3RFA8pfxMZZS/JbyF3aMsJj9uHHVU=";
    ohmyzsh =
      gh "ohmyzsh" "ohmyzsh" "76ffd9e22acc7f11ca501f03d6999adbdb9baa61"
        "sha256-1E/jENGDp7ZsWX5URjmD0x7ccnGbij7O0FshOS3FxRU=";
    zsh-vi-mode =
      gh "jeffreytse" "zsh-vi-mode" "08bd1c04520418faee2b9d1afbc410ee1a59a8f1"
        "sha256-WdZHCVxVVOs4HyG5f56vAA17UWYOvb9Yf6v7M1RIdU4=";
    powerlevel10k =
      gh "romkatv" "powerlevel10k" "604f19a9eaa18e76db2e60b8d446d5f879065f90"
        "sha256-J8qKLkKYd62LuUY2y6Hy+AaokKVDSTucCNQwVQeAaxo=";
    zsh-completions =
      gh "zsh-users" "zsh-completions" "f0b1a348a15d9ce710c9487725e103ab8239b828"
        "sha256-AT+GjA3il2rrAk/ti+PzfujsxT6pXCFdJZyAePpmG5o=";
    # Without the git submodules: `modules/completion/external` is
    # `zsh-completions`, which is loaded above.
    prezto =
      gh "sorin-ionescu" "prezto" "73ae7f11280adcc061c15ebb2f494954c2cc8a38"
        "sha256-tsLDpea/mfBdfpIySfSXsrAdgPuioNiQunMfWgwQd6U=";
    zsh-autosuggestions =
      gh "zsh-users" "zsh-autosuggestions" "85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5"
        "sha256-KmkXgK1J6iAyb1FtF/gOa0adUnh1pgFsgQOUnNngBaE=";
    zsh-syntax-highlighting =
      gh "zsh-users" "zsh-syntax-highlighting" "1d85c692615a25fe2293bdd44b34c217d5d2bf04"
        "sha256-VMne38IQwqB4jwGUI2f3eEiSkT2ww7+G5ch7w+65GT0=";
    zsh-history-substring-search =
      gh "zsh-users" "zsh-history-substring-search" "14c8d2e0ffaee98f2df9850b19944f32546fdea5"
        "sha256-KHujL1/TM5R3m4uQh2nGVC98D6MOyCgQpyFf+8gjKR0=";
    zsh-bd =
      gh "Tarrasch" "zsh-bd" "646f06d9b6a840926a671fdc2da196d4eecfc305"
        "sha256-JAC9u7IzkW0b7J43w4c+yLuPGdvMtxBlobrQwlyvVcM=";
  };

  plugin = dir: file: { inherit dir file; };
  deferred = dir: file: (plugin dir file) // { defer = true; };

  plugins = [
    (plugin src.zsh-defer "zsh-defer.plugin.zsh")

    # OMZ plugins.
    (plugin "${src.ohmyzsh}/plugins/gitfast" "gitfast.plugin.zsh")
    (plugin "${src.ohmyzsh}/plugins/gcloud" "gcloud.plugin.zsh")
    (plugin "${src.ohmyzsh}/plugins/colored-man-pages" "colored-man-pages.plugin.zsh")
    (plugin "${src.ohmyzsh}/plugins/command-not-found" "command-not-found.plugin.zsh")

    # Enable VIM mode.
    (plugin src.zsh-vi-mode "zsh-vi-mode.plugin.zsh")
    # Quickly go back with 'bd'.
    (deferred src.zsh-bd "bd.plugin.zsh")

    # Prompt plugin.
    (plugin src.powerlevel10k "powerlevel10k.zsh-theme")

    # Completion plugins.
    (plugin src.zsh-completions "zsh-completions.plugin.zsh")
    (plugin "${src.prezto}/modules/completion" "init.zsh")

    # These core plugins are loaded at the end.
    (deferred src.zsh-autosuggestions "zsh-autosuggestions.plugin.zsh")
    (deferred src.zsh-syntax-highlighting "zsh-syntax-highlighting.plugin.zsh")
    (deferred src.zsh-history-substring-search "zsh-history-substring-search.plugin.zsh")
  ];

  load =
    {
      dir,
      file,
      defer ? false,
    }:
    ''
      fpath+=( "${dir}" )
      ${lib.optionalString defer "zsh-defer "}source "${dir}/${file}"
    '';
in
{
  inherit src;

  init =
    pkgs:
    # zsh
    ''
      # Settings for Plugins.
      local ZVM_LAZY_KEYBINDINGS=true
      # Somehow zsh-vi-mode overwrites CTRL+R. https://github.com/jeffreytse/zsh-vi-mode/issues/242

      local ZVM_INIT_MODE=sourcing
      local ZSH_AUTOSUGGEST_USE_ASYNC=true
      local ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=247'

      local GITSTATUS_DAEMON="${lib.getExe pkgs.gitstatus}";
      local GITSTATUS_AUTO_INSTALL=0 # Dont't install gitstatusd.

      # Loading plugins ==============================================================
      ${lib.concatMapStrings load plugins}
      # ==============================================================================
    '';
}
