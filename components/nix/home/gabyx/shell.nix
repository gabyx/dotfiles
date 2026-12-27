{
  config,
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:
let
  plugins = pkgsUnstable.callPackage ../config/zsh/plugins.nix { };
in
{
  home.sessionVariables = {
    KUBECONFIG = "${config.xdg.configHome}/kube/config:${config.home.homeDirectory}/.kube/config";

    GOPATH = "${config.xdg.cacheHome}/go";

    BAT_THEME = "Monokai Extended";
  };

  home.packages = [ pkgs.nix-zsh-completions ];

  programs = {
    zsh = {
      enable = true;

      enableCompletion = false;
      syntaxHighlighting.enable = false;

      dotDir = "${config.xdg.configHome}/zsh";

      # Zsh options: http://zsh.sourceforge.net/Doc/Release/Options.html
      history = {
        path = "\${CUSTOM_HISTFILE:-$ZDOTDIR/.zsh_history}";
        size = 10000000; # How many lines of history to keep in memory
        save = 10000000; # Number of history entries to save to disk
        extended = true; # Write the history file in the ":start:elapsed;command" format.
        share = true; # Share history between all sessions.
        expireDuplicatesFirst = true; # Expire duplicate entries first when trimming history.
        ignoreDups = true; # Don't record an entry that was just recorded again.
        ignoreAllDups = true; # Delete old recorded entry if new entry is a duplicate.
        findNoDups = true; # Do not display a line previously found.
        ignoreSpace = true; # Don't record an entry starting with a space.
        saveNoDups = true; # Don't write duplicate entries in the history file.
      };

      initContent = lib.mkMerge [
        (lib.mkBefore
          # Zsh
          ''
            # Make path unique.
            typeset -U path PATH

            # Zsh options: http://zsh.sourceforge.net/Doc/Release/Options.html
            # The other history options are set in `programs.zsh.history`.
            setopt BANG_HIST                 # Treat the '!' character specially during expansion.
            setopt INC_APPEND_HISTORY        # Write to the history file immediately, not when the shell exits.
            setopt HIST_REDUCE_BLANKS        # Remove superfluous blanks before recording entry.
            setopt HIST_VERIFY               # Don't execute immediately upon history expansion.
            setopt HIST_BEEP                 # Beep when accessing nonexistent history.

            # Directory stack.
            setopt AUTO_PUSHD                # Push the current directory visited on the stack.
            setopt PUSHD_IGNORE_DUPS         # Do not store duplicates in the stack.
            setopt PUSHD_SILENT              # Do not print the directory stack after pushd or popd.

            export LANG="en_US.UTF-8";

            # New files are only accessible by the user (files 600, directories 700).
            umask 077
          ''
        )
        (lib.mkAfter (plugins.init pkgsUnstable))
        (lib.mkAfter
          # Zsh
          ''
            # Wezterm shell integration.
            if [ -n "$WEZTERM_EXECUTABLE" ]; then
                source "${../config/wezterm/shell-integration.sh}"
            fi

            # Prompt setup.
            # To customize prompt, run 'p10k configure' and copy the result
            # to `config/zsh/p10k.zsh` in the Nix config.
            source "${../config/zsh/p10k.zsh}"

            # Direnv hook.
            if command -v direnv &>/dev/null; then
                eval "$(direnv hook zsh)"
            fi
            # # Direnv-Instant. (only use one of both)
            # if command -v direnv-instant &>/dev/null; then
            #     eval "$(direnv-instant hook zsh)"
            # fi

            # Zoxide hook.
            if command -v zoxide &>/dev/null; then
                eval "$(zoxide init zsh)"
            fi

            # Television fuzzy finder.
            if command -v tv &>/dev/null; then
                eval "$(tv init zsh)"
            fi

            # Aliases
            source "${../config/shell/aliases.bash}"
            source "${../config/shell/aliases.zsh}"

            # Tmux start.
            source "${../config/zsh/zshrc-tmux.zsh}"
          ''
        )
        (lib.mkAfter
          # Zsh
          ''
            # Keybindings ==================================================================
            # To see the key characters press `CTRL+V` and afterwards the combination in
            # a normal shell.
            # Del/Home/End
            bindkey "^[[H" beginning-of-line
            bindkey "^[[F" end-of-line
            bindkey "^[[3~" delete-char

            # Ctrl+ Left/Right, for word back and forward movement.
            bindkey "^[[1;5C" forward-word
            bindkey "^[[1;5D" backward-word
            export WORDCHARS='*?_-.[]~&;!#$%^(){}<>'

            # Keybindings for substring search plugin.
            # Maps up and down arrows and Alt+k, Alt+j
            bindkey -M main '^[[A' history-substring-search-up
            bindkey -M main '^[[B' history-substring-search-down
            bindkey -M main '^[k' history-substring-search-up
            bindkey -M main '^[j' history-substring-search-down

            zmodload zsh/complist
            bindkey -M menuselect 'h' vi-backward-char
            bindkey -M menuselect 'k' vi-up-line-or-history
            bindkey -M menuselect 'l' vi-forward-char
            bindkey -M menuselect 'j' vi-down-line-or-history

            # Ctrl+Space and Ctrl+f for accept the autosuggestion.
            bindkey '^ ' autosuggest-accept
            bindkey '^f' autosuggest-accept

            # Television (`tv init zsh` binds only the `main` keymap).
            # - Ctrl+T: Smart autocomplete with `channel_triggers`.
            # - Ctrl+R: Shell history.
            for m in emacs viins; do
                bindkey -M "$m" '^T' tv-smart-autocomplete
                bindkey -M "$m" '^R' tv-shell-history
            done
          ''
        )
      ];
    };

    bash = {
      enable = true;

      historySize = 10000000;
      historyFileSize = 10000000;
      historyControl = [
        "erasedups"
        "ignorespace"
      ];

      shellOptions = [
        "histappend"
        "checkwinsize"
        "extglob"
        "globstar"
      ];

      initExtra =
        # Bash
        ''
          # Prompt setup.
          PS1='\[\e[36m\]  \w\[\e[0m\]\n❯ '

          # Wezterm shell integration.
          if [ -n "$WEZTERM_EXECUTABLE" ]; then
              source "${../config/wezterm/shell-integration.sh}"
          fi

          # Direnv hook.
          if command -v direnv &>/dev/null; then
              eval "$(direnv hook bash)"
          fi

          # Zoxide hook.
          if command -v zoxide &>/dev/null; then
              eval "$(zoxide init bash)"
          fi

          # Television fuzzy finder.
          if command -v tv &>/dev/null; then
              eval "$(tv init bash)"
          fi

          # Aliases
          source "${../config/shell/aliases.bash}"

          # Tmux start.
          source "${../config/zsh/zshrc-tmux.zsh}"
        '';
    };

    nix-search-tv = {
      enable = true;
      settings = {
        indexes = [
          "nixpkgs"
          "home-manager"
          "nixos"
        ];
      };
    };

    television = {
      enable = true;

      settings = {
        history_size = 500;

        # Vim-like keybindings. The input bar always takes typed letters
        # (no normal mode), therefore only `ctrl-` keys are used.
        # Keys not set here keep the default action of `tv`.
        keybindings = {
          # Application control.
          esc = "quit";
          ctrl-c = "quit";

          # Navigation in the results list.
          ctrl-j = "select_next_entry";
          ctrl-n = "select_next_entry";
          down = "select_next_entry";
          ctrl-k = "select_prev_entry";
          ctrl-p = "select_prev_entry";
          up = "select_prev_entry";

          # Query history.
          ctrl-down = "select_next_history";
          ctrl-up = "select_prev_history";

          # Multi-selection.
          tab = "toggle_selection_down";
          backtab = "toggle_selection_up";
          enter = "confirm_selection";

          # Preview scrolling.
          ctrl-d = "scroll_preview_half_page_down";
          ctrl-u = "scroll_preview_half_page_up";
          pagedown = "scroll_preview_half_page_down";
          pageup = "scroll_preview_half_page_up";

          # Data operations.
          ctrl-y = "copy_entry_to_clipboard";
          ctrl-r = "reload_source";
          ctrl-s = "cycle_sources";
          ctrl-f = "cycle_previews";

          # UI features.
          ctrl-t = "toggle_remote_control";
          ctrl-x = "toggle_action_picker";
          ctrl-o = "toggle_preview";
          ctrl-l = "toggle_layout";
          f1 = "toggle_help";
          f12 = "toggle_status_bar";

          # Input field (as in Vim insert mode).
          backspace = "delete_prev_char";
          ctrl-h = "delete_prev_char";
          ctrl-w = "delete_prev_word";
          delete = "delete_next_char";
          left = "go_to_prev_char";
          right = "go_to_next_char";
          home = "go_to_input_start";
          ctrl-a = "go_to_input_start";
          end = "go_to_input_end";
          ctrl-e = "go_to_input_end";
        };

        ui = {
          # input_bar.border_type = "plain";
          # preview_panel.border_type = "plain";
          status_bar.hidden = true;
          # results_panel.border_type = "plain";
          use_nerd_font_icons = true;
          ui_scale = 100;
          theme = "astrodark";
        };

        shell_integration.keybindings = {
          smart_autocomplete = "ctrl-t";
          command_history = "ctrl-r";
        };

        shell_integration.channel_triggers = {
          "channels" = [
            "tv"
          ];
          "dirs" = [
            "cd"
            "exa"
            "ll"
            "ls"
            "rmdir"
          ];
          "files" = [
            "cat"
            "bat"
            "less"
            "nvim"
            "v"
            "rm"
            "mv"
            "cp"
            "touch"
            "open"
          ];
          "gh-issues" = [
            "gh issue view"
            "gh issue edit"
            "gh issue close"
          ];
          "gh-prs" = [
            "gh pr checkout"
            "gh pr view"
            "gh pr review"
            "gh pr merge"
          ];
          "git-branch" = [
            "git checkout"
            "git switch"
            "git merge"
            "git rebase"
            "git branch"
          ];
          "git-files" = [
            "git add"
            "git restore"
            "git diff"
          ];
          "git-log" = [
            "git show"
            "git log"
          ];
          "git-stash" = [
            "git stash pop"
            "git stash apply"
            "git stash show"
          ];
          "git-worktrees" = [ "git worktree" ];
          "just-recipes" = [ "just" ];
          "make-targets" = [ "make" ];
          "man-pages" = [ "man" ];
          "nix-search-tv" = [
            "nix shell nixpkgs#"
            "nix run nixpkgs#"
          ];
          "podman-images" = [
            "podman run"
            "podman rmi"
            "podman pull"
          ];
          "procs" = [ "kill" ];
          "ssh-hosts" = [
            "ssh"
            "scp"
            "rsync"
          ];
          "tmux-sessions" = [
            "tmux attach-session"
            "tmux attach"
          ];
          "zoxide" = [
            "z"
          ];
        };
      };
    };
  };

  xdg.configFile."wezterm".source = "${../config/wezterm}";

  # Colors from astrotheme 4.11.0 `palettes/astrodark.lua`.
  xdg.configFile."television/themes/astrodark.toml".source =
    (pkgsUnstable.formats.toml { }).generate "television-theme-astrodark"
      {
        background = "#1A1D23"; # ui.base
        border_fg = "#3A3E47"; # ui.border
        text_fg = "#ADB0BB"; # ui.text_active
        dimmed_text_fg = "#696C76"; # syntax.comment
        input_text_fg = "#ADB0BB"; # ui.text_active
        result_count_fg = "#DFAB25"; # syntax.yellow
        result_name_fg = "#5EB7FF"; # syntax.blue
        result_line_number_fg = "#DFAB25"; # syntax.yellow
        result_value_fg = "#9B9FA9"; # ui.text
        selection_fg = "#ADB0BB"; # ui.text_active
        selection_bg = "#26343F"; # ui.selection
        match_fg = "#F5983A"; # syntax.orange
        preview_title_fg = "#50A4E9"; # ui.title
        channel_mode_fg = "#1A1D23"; # ui.base
        channel_mode_bg = "#87C05F"; # syntax.green
        remote_control_mode_fg = "#1A1D23"; # ui.base
        remote_control_mode_bg = "#DFAB25"; # syntax.yellow
        action_picker_mode_fg = "#1A1D23"; # ui.base
        action_picker_mode_bg = "#DD97F1"; # syntax.purple
        send_to_channel_mode_fg = "#1A1D23"; # ui.base
        send_to_channel_mode_bg = "#4AC2B8"; # syntax.cyan
      };
}
