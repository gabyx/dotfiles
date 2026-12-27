#!/usr/bin/env bash
rm -rf "$HOME/.config/ardour9"
rm -rf "$HOME/.config/avizo"
# Keep the Bazecor state, delete only the file managed by Home Manager.
rm -f "$HOME/.config/Bazecor/config.json"
rm -rf "$HOME/.config/bluetooth"
rm -rf "$HOME/.config/btop"
# rm -rf "$HOME/.config/claude"
rm -rf "$HOME/.config/containers"
rm -rf "$HOME/.config/copyq"
rm -rf "$HOME/.config/direnv"
rm -rf "$HOME/.config/dive"
rm -rf "$HOME/.config/dygma"
rm -rf "$HOME/.config/easyeffects"
rm -rf "$HOME/.config/eza"
rm -rf "$HOME/.config/flashfocus"
rm -rf "$HOME/.config/fontconfig"
rm -rf "$HOME/.config/fzf"
rm -rf "$HOME/.config/ghostty"
rm -rf "$HOME/.config/git"
rm -rf "$HOME/.config/kitty"
rm -rf "$HOME/.config/lazygit"
rm -rf "$HOME/.config/lf"
rm -rf "$HOME/.config/newsflash"
rm -rf "$HOME/.config/nixpkgs"
rm -rf "$HOME/.config/process-compose"
rm -rf "$HOME/.config/shell"
rm -rf "$HOME/.config/tmate"
rm -rf "$HOME/.config/tmux"
rm -rf "$HOME/.config/vimium"
rm -rf "$HOME/.config/vlc"
rm -rf "$HOME/.config/wezterm"
rm -rf "$HOME/.config/zathura"
# Keep `.zsh_history`, delete everything else in the folder.
find "$HOME/.config/zsh" -mindepth 1 -maxdepth 1 -not -name ".zsh_history" -exec rm -rf {} +

# Chezmoi removal (`migration/plan.md`): delete the files which chezmoi
# deployed and Home Manager links now. Run once before the first `switch`.
# Removing `~/.config/yubikey/u2f_keys` disables pam_u2f until the
# activation links it again: keep a root shell open.

# Whole folders (content was chezmoi-managed only).
rm -rf "$HOME/.config/age"
rm -rf "$HOME/.config/bitwarden"
rm -rf "$HOME/.config/chezmoi" # chezmoi config, state db, temporary key
rm -rf "$HOME/.config/gnupg"   # only chezmoi files; becomes the new GnuPG home
rm -rf "$HOME/.config/sops"
rm -rf "$HOME/.config/vpn"

# Individual files (folder contains program state or files not managed by chezmoi).
rm -f "$HOME/.config/khal/config" "$HOME/.config/khal/nextmeeting-conf.json"
rm -f "$HOME/.config/nix/nix.conf"
rm -f "$HOME/.config/rbw/config.json" "$HOME/.config/rbw/README.md"
rm -f "$HOME/.config/restic/backup-pass" "$HOME/.config/restic/general-excludes.txt"
rm -f "$HOME/.config/vdirsyncer/config" \
    "$HOME/.config/vdirsyncer/google-calendar-client-"{id,secret} \
    "$HOME/.config/vdirsyncer/google-work-calendar-client-"{id,secret}
rm -f "$HOME/.config/yubikey/u2f_keys" "$HOME/.config/yubikey/README.md"
rm -f "$HOME/.ssh/config" \
    "$HOME/.ssh/gabyx"{,_s1,_s2}"_ed25519_fido2_yubikey"{,.pub} \
    "$HOME/.ssh/"{gabyx_ed25519,gabyx_rsa,codeberg_ed25519,github_ed25519}.pub
rm -f "$HOME/.gnupg/gpg.conf"

chmod -R u=rwX,go= ~/.config
