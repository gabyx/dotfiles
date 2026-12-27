{
  config,
  lib,
  pkgsUnstable,
  ...
}:
let
  homeDir = config.home.homeDirectory;
  gitDir = ../config/git;
  tools = gitDir + "/tools";

  diffTool = "nvim-gabyx";
  mergeTool = "nvim-gabyx";

  # Use the include file `file` if any remote URL matches one of `urls`.
  includeIfRemote =
    file: urls:
    map (url: {
      condition = "hasconfig:remote.*.url:${url}";
      path = "${gitDir + "/${file}"}";
    }) urls;

  difftoolCmd = name: ''"${tools}/diff-tools/launch.sh" ${name} "$LOCAL" "$REMOTE"'';
  mergetoolCmd =
    name: ''"${tools}/merge-tools/launch.sh" ${name} "$BASE" "$LOCAL" "$REMOTE" "$MERGED"'';
in
{
  programs.git = {
    enable = true;
    # Same package as in `packages.nix`.
    package = pkgsUnstable.git;

    includes =
      (includeIfRemote "gitconfig-github" [
        "git@github.com:*/**"
        "https://github.com/**"
      ])
      ++ (includeIfRemote "gitconfig-gitlab" [
        "git@gitlab.com:*/**"
        "https://gitlab.com/**"
      ])
      ++ (includeIfRemote "gitconfig-codeberg" [
        "ssh://git@codeberg.org/**"
        "https://codeberg.org/**"
      ])
      ++ [
        { path = "${gitDir + "/gitconfig-shared"}"; }
        { path = "${gitDir + "/gitconfig-delta"}"; }
        { path = "${gitDir + "/gitconfig-tig"}"; }
      ];

    settings = {
      core = {
        editor = "nvim-gabyx";
        ignorecase = false;
        autocrlf = false;
        symlinks = true;
        longpaths = true;
        abbrev = 10;
        fsmonitor = false;
        pager = "delta";
        excludesFile = "${gitDir + "/gitignore"}";
      };

      user = {
        name = "Gabriel Nützi";
        signingkey = "F24F52A877FC8A640A836E1DF9E3B0FF9D4E7A81"; # GPG key fingerprint (public). gitleaks:allow
      };

      commit = {
        gpgsign = true;
        template = "${gitDir + "/commit-template.txt"}";
      };
      tag.gpgsign = true;

      interactive.diffFilter = "${lib.getExe pkgsUnstable.delta} --color-only --features=interactive";

      push = {
        autoSetupRemote = true;
        default = "upstream";
        followTags = false;
      };
      pull.ff = "only";
      fetch.prune = true;

      delta.features = "gabyx";

      alias = {
        hooks = "!githooks-cli";
        is-lfs-tracked = ''! "${tools}/git-scripts/is-lfs-tracked.sh"'';
      };

      githooks = {
        installDir = "${homeDir}/.githooks";
        cloneUrl = "https://github.com/gabyx/githooks.git";
        cloneBranch = "main";
        installMode = "manual";
        pathForUseCoreHooksPath = "${homeDir}/.githooks/templates/hooks";
        runner = "githooks-runner";
        dialog = "githooks-dialog";
        maintainedHooks = "!all, applypatch-msg, pre-applypatch, post-applypatch, pre-commit, pre-merge-commit, prepare-commit-msg, commit-msg, post-commit, pre-rebase, post-checkout, post-merge, pre-push, post-rewrite";
        updateCheckEnabled = true;
        containerizedHooksEnabled = true;
        containerManager = "podman,docker";
      };

      init.defaultBranch = "main";

      filter.lfs = {
        process = "git-lfs filter-process";
        required = true;
        clean = "git-lfs clean -- %f";
        smudge = "git-lfs smudge -- %f";
      };

      diff = {
        algorithm = "histogram";
        tool = diffTool;
        guitool = diffTool;
        colorMoved = "default";
      };

      difftool = {
        prompt = false;

        vscode = {
          cmd = difftoolCmd "vscode";
          path = "code";
        };
        difftastic = {
          cmd = difftoolCmd "difftastic";
          path = "difft";
        };
        bcompare = {
          cmd = difftoolCmd "bcompare";
          path = "bcomp";
          useUnixVariant = true;
        };
        nvim = {
          cmd = difftoolCmd "nvim";
          path = "nvim";
        };
        vimdiff.path = "nvim";
      };

      merge = {
        tool = mergeTool;
        guitool = mergeTool;
        conflictstyle = "diff3";
      };

      mergetool = {
        prompt = false;

        vscode = {
          cmd = mergetoolCmd "vscode";
          keepBackup = false;
          trustExitCode = false;
          path = "code";
        };
        bcompare = {
          cmd = mergetoolCmd "bcompare";
          keepBackup = false;
          trustExitCode = true;
          path = "bcomp";
        };
        nvim = {
          cmd = mergetoolCmd "nvim";
          keepBackup = false;
          trustExitCode = false;
          path = "nvim";
        };
        vimdiff.path = "nvim";
      };

      rerere.enabled = true;
      rebase.autosquash = true;
      color.ui = true;
      status.showUntrackedFiles = "all";
    };
  };
}
