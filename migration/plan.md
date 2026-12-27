# Plan: Remove chezmoi, deploy secrets with agenix (NixOS decrypts, Home Manager links)

## Context

Chezmoi (source root `components/config`, set in `.chezmoiroot`) deploys the age-encrypted
secrets from the submodule `components/secrets` and some plain files into `~/.config`,
`~/.ssh` and `~/.gnupg`. All other configuration is already in Home Manager
(`components/nix/home/gabyx/config.nix`). After this migration, the NixOS agenix module
decrypts the secrets with the host key `/persist/etc/ssh/host-ed25519` to `/run/agenix`, Home
Manager creates the symlinks in `~/.config` and `~/.ssh`, and chezmoi is no longer used.

Constraints from the request:

- Move files only with `git mv` (or `mv` + `git add`/`git rm` where a file crosses the
  main-repo/submodule boundary). The bytes of every age-encrypted file stay unchanged
  during the migration steps 1–10. The user re-encrypts all files to the host keys once,
  in a separate step after the migration (Step 11).
- Keep the chezmoi permissions.
- Port only `run_once_after_1-install-pgp-keys.sh` and `run_once_after_4-install-terminfo.sh`.
  The other `run_*` scripts are not ported.
- `gpg.conf` goes to `components/secrets/config/gnupg/`, and the GnuPG home directory becomes
  `$XDG_CONFIG_HOME/gnupg` (user decision).

## Decisions

1. **Identity: only the host key decrypts.** `age.identityPaths` stays as in
   `components/nix/nixos/secrets.nix:15-25` (`/persist/etc/ssh/host-ed25519`). The chezmoi key
   and the 3 fido2-hmac identities stay as recipients in `agenix-rules.nix`, but no
   deployment uses them for decryption.
   The agenix **Home Manager** module cannot use this key: it decrypts in the systemd user
   unit `agenix.service`, which runs as the user, and the host key is `root:root` 0600
   (`secrets.nix:20-21`). The module skips an unreadable identity (`test -r "$identity" ||
   continue` in `age-home.nix`) and the decryption fails. Therefore the **NixOS** agenix
   module (activation script, runs as root) decrypts the secrets, with
   `owner = <user>` and the chezmoi `mode`, to `/run/agenix/<name>`. Home Manager then
   creates the symlinks in `$HOME` with `config.lib.file.mkOutOfStoreSymlink "/run/agenix/<name>"`.
   Agenix itself writes nothing into `/home`, for two reasons:
   - `agenixInstall` runs before the `users` activation script (`users.deps = [ "agenixInstall" ]`
     in `age.nix`).
   - At boot, the activation runs before systemd mounts `/home`, because `/home` is a separate
     btrfs subvolume (`hosts/desktop/filesystem.nix:21`, `hosts/tuxedo-pulse-14/filesystem.nix:17`).
   The agenix Home Manager import in `components/nix/home/gabyx/secrets.nix` is removed
   because it is no longer used.
2. **Files in `.chezmoiignore`.** Chezmoi did not deploy these on NixOS, so agenix does not
   deploy them either: `chezmoi/key.age`, `element/*`, `google-chrome/Default/Bookmarks.age`,
   and the SSH keys `gabyx_ed25519`, `gabyx_rsa`, `github_ed25519`, `codeberg_ed25519`
   (private parts). They are moved and renamed like the other files, and they are listed in
   `agenix-rules.nix`, except `chezmoi/key.age` (passphrase-encrypted, no recipients).
2a. **Evolution and GNOME Online Accounts: agenix secrets without a link in `~/.config`.**
   The files in `secrets/config/evolution/**` and `secrets/config/goa-1.0/**` are NixOS
   `age.secrets` entries like the others, so agenix decrypts them to
   `/run/agenix/evolution/…` and `/run/agenix/goa-1.0/…` (owner = user). Home Manager creates
   no symlink and no copy into `~/.config/evolution` or `~/.config/goa-1.0`, because Evolution
   and goa-daemon rewrite these files. The user copies them by hand with the new command
   `gabyx secret apply-evolution` (Step 10).
3. **"Symlink files".** The 47 symlinks in `components/config/{dot_config,private_dot_ssh}` are
   moved with `git mv` to `components/nix/home/gabyx/config/<new-rel-path>`. Then the adjusted
   `just move-all-to-secrets` recipe re-points them to the new secrets paths. This is the
   pattern of `components/nix/nixos/secrets/*.age` + `agenix-rules.nix`. Nix references
   these symlinks with `builtins.path { path = ./config/<rel>; }`, as in
   `components/nix/nixos/nix-cache.nix:5`.
4. **Regular (non-symlink) files** in `components/config/dot_config` and the `.pub` files in
   `components/config/private_dot_ssh` also move to `components/nix/home/gabyx/config/<rel>`
   (not secret). The public keys stay in the main repo because
   `components/nix/nixos/settings.nix:55,80` reads `gabyx_ed25519.pub` and `build-iso` builds
   without the submodule.
5. **GnuPG private keys.** Chezmoi deployed `~/.config/gnupg/*-private.asc.age` and
   `*-private.passphrase.age` still encrypted (no `encrypted_` prefix), mode 0400, and only
   `install-pgp-keys.sh` read them. Agenix can only deploy decrypted files. These 6 secrets
   therefore get no symlink in `~/.config/gnupg` (the new GnuPG home directory). they are not decrypted with agenix and just `xdg.configFiles.xxx` symlinked to ~/.config/gnupg/..., and the PGP install unit reads them there.
6. **Store-symlinked plain files** (`.pub`, `*-public.asc`, `khal/config`, …) are Home Manager
   symlinks into the Nix store (mode 0444, owner root). Chezmoi gave some of them 0400
   (`private_readonly_*.pub`, `*-public.asc`). OpenSSH and GnuPG do not check the mode of
   public key files. Exact chezmoi modes are kept for all agenix secrets and directories.

## Prefix and path mapping

Per path component, remove the chezmoi attributes `encrypted_`, `private_`, `readonly_`,
`executable_` (in this order); `dot_config/` is removed as a level; `private_dot_ssh` → `ssh`;
`private_dot_gnupg` → `gnupg`. The `.age` suffix stays. Examples:

| Old (in `components/secrets/config/`)                                                          | New (in `components/secrets/config/`)                    |
| ---------------------------------------------------------------------------------------------- | -------------------------------------------------------- |
| `dot_config/age/encrypted_private_gabyx-s1-fido2-hmac.identity.age`                            | `age/gabyx-s1-fido2-hmac.identity.age`                   |
| `dot_config/private_sops/encrypted_private_readonly_sdsc-ordes-fega-infra.agekey.age.age`      | `sops/sdsc-ordes-fega-infra.agekey.age.age`              |
| `dot_config/evolution/private_mail/encrypted_private_filters.xml.age`                          | `evolution/mail/filters.xml.age`                         |
| `dot_config/gnupg/private_readonly_gabyx-rsa4096-private.asc.age`                              | `gnupg/gabyx-rsa4096-private.asc.age`                    |
| `private_dot_ssh/encrypted_private_readonly_executable_gabyx_s1_ed25519_fido2_yubikey.pub.age` | `ssh/gabyx_s1_ed25519_fido2_yubikey.pub.age`             |
| `dot_config/chezmoi/key.age`, `dot_config/google-chrome/Default/Bookmarks.age`                 | `chezmoi/key.age`, `google-chrome/Default/Bookmarks.age` |

The same relative path is used for the symlinks under `components/nix/home/gabyx/config/`.

## Steps

### Step 1: Secrets submodule (`components/secrets`)

1. A script in `migration/rename-secrets.sh` computes the new path per the mapping and runs
   `git -C components/secrets mv <old> <new>` for every file under `config/dot_config` and
   `config/private_dot_ssh`. Print the old→new list first (dry run), check for name collisions,
   then run it.
2. Cross-repo moves (bytes unchanged, `mv` then `git add` in the submodule and `git rm --cached`
   in the main repo):
   - `components/config/dot_config/element/encrypted_element-keys.txt` (armored age file)
     → `components/secrets/config/element/element-keys.txt.age`.
   - `components/config/private_dot_gnupg/gpg.conf.tmpl` → `components/secrets/config/gnupg/gpg.conf`,
     then render it (NixOS branch only):
     ```
     keyserver hkps://keys.openpgp.org
     default-key F24F52A877FC8A640A836E1DF9E3B0FF9D4E7A81
     ```
3. `components/secrets/justfile` `re-encrypt`: replace the read of
   `~/.config/chezmoi/chezmoi.yaml` with the recipient list from the new
   `agenix-rules.nix` (`nix eval --json -f …/agenix-rules.nix` → unique `publicKeys`).
4. Commit in the submodule first.

### Step 2: Main repo moves

1. `git mv` each symlink in `components/config/dot_config/**` and
   `components/config/private_dot_ssh/*.age` to `components/nix/home/gabyx/config/<new-rel>`
   (same script, second mode).
2. `git mv` the regular files:
   - `dot_config/gnupg/private_readonly_*-public.asc` → `config/gnupg/*-public.asc`
   - `dot_config/khal/config`, `dot_config/restic/general-excludes.txt`,
     `dot_config/{goa-1.0,rbw,yubikey}/README.md` → same relative path under `config/`
   - `dot_config/vdirsyncer/config.tmpl` → `config/vdirsyncer/config` (file has no template
     directives; content unchanged)
   - `private_dot_ssh/private_readonly_*.pub` → `config/ssh/*.pub`
3. Update `components/nix/nixos/settings.nix:55,80` to
   `../home/gabyx/config/ssh/gabyx_ed25519.pub`.
4. `git rm` chezmoi-only files: `.chezmoiroot`, `components/config/.chezmoi.yaml.tmpl`,
   `.chezmoiexternal.yaml.tmpl`, `.chezmoiignore`, `.chezmoiversion`, all
   `components/config/run_*.sh`. `components/config/keyboard` and `components/config/docs` stay
   (`keyboard.nix:35,41` and `treefmt.parts.nix:35` use them).
   `.env.tmpl` and `docs/nixos/.env-vm.tmpl` are not chezmoi templates and stay.

### Step 3: Adjust the secrets recipes in `justfile` (lines 524–575)

- `create-links-from-secrets`: after stripping `^.*?secrets/`, map a leading `config/` to
  `nix/home/gabyx/config/`; other paths (`nix/…`) stay as now.
- `move-to-secrets`: inverse mapping; a file under `nix/home/gabyx/config/<rel>` goes to
  `secrets/config/<rel>`, other files to `secrets/<file>` as now.
- `move-all-to-secrets`: unchanged `fd` calls; it then deletes and recreates all `.age`
  symlinks outside `secrets/`.
- Run `just move-all-to-secrets` and `git add` the re-pointed symlinks.

### Step 4: `components/nix/home/gabyx/config/agenix-rules.nix`

Same form as `components/nix/hosts/vm-nixbot/secrets/agenix-rules.nix`. Keys are paths relative
to the file (for `RULES=./agenix-rules.nix agenix -e <rel>`):

```nix
let
  publicKeys = [
    "age1messaj8qqseag2nuvr5d453qqnkszt3rmwldvpjw8fapd0xfkajs7x6mld" # chezmoi key
    "age1whpvz74mz67p0x86ex6yx88pdz3q7cs4h6mchwqky68axglf354s2atpha" # gabyx-normal-fido2-hmac
    "age1q926ezrgufxzgfaj3v0dzg6tz2u9wprypmz9ukqjea0l0dpxlqzqfp6jmf" # gabyx-s1-fido2-hmac
    "age1unj7ay9ncjlzeqmcrmz8pakawcljtphlppkuhfsafxvxgqaxku4qhmfhej" # gabyx-s2-fido2-hmac
    hostTuxedo
    hostDesktop
  ];

  # Host Keys (Desktop)
  # Private key must be placed manually.
  hostDesktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEpmbTaLprMrAofmt2vmF3qlB0Kah2qLRQKv4zJ+pmS7 nixos@nixos-desktop";

  # Host Keys (Tuxedo)
  # Private key must be placed manually.
  hostTuxedo = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDiYpUkjzmeLpSwKoYaycY8QrFsSzOmQXuLXTVJobBJd nixos@nixos-tuxedo";
in {
  "ssh/config.age" = { inherit publicKeys; };
  # … one entry per .age file except chezmoi/key.age
}
```

Not verified: whether every file is encrypted to all 4 recipients (e.g.
`gnupg/gabyx-rsa4096-private.asc.age` has one `X25519` stanza). This only matters for a later
`agenix -r` in Step 11.

### Step 5: Secrets list, NixOS decryption, Home Manager links

Three files:

1. `components/nix/home/gabyx/config/secrets-list.nix`: one list of
   `{ src; target ? null; mode; }`, `src` relative to `components/nix/home/gabyx/config`
   (the symlinks from Step 2/3), `target` relative to `$HOME`. The secret name is
   `name = lib.removeSuffix ".age" src`, for example `ssh/config`,
   `evolution/sources/<hash>.source`, `sops/gravis-infra.agekey.age`. So the tree under
   `/run/agenix` has the same layout as the source folder. The NixOS agenix module creates
   the subdirectories (`mkdir -p "$(dirname "$_truePath")"` in `age.nix`; checked in the 3
   agenix sources in `/nix/store`, not checked for the locked revision `5e5b88a0`).
2. NixOS module `components/nix/nixos/secrets-user.nix`, imported in
   `components/nix/nixos/secrets.nix`. Enabled with
   `lib.mkIf (config.settings.secrets.enable && lib.hasPrefix "home-gabyx" config.settings.user.profile)`
   (profiles `home-gabyx`, `home-gabyx-work`; not `home-vm`). For each list entry:
   `age.secrets.${name} = { file = builtins.path { path = ../home/gabyx/config + "/${src}"; }; owner = config.settings.user.name; group = config.users.users.${config.settings.user.name}.group; inherit mode; };`
   No `path` option, so each file stays at `/run/agenix/<name>`.
3. Home Manager module `components/nix/home/gabyx/config-secrets.nix` (imported in `home.nix`),
   enabled with `lib.mkIf osConfig.settings.secrets.enable`. For each entry with `target`:
   `home.file.${target}.source = config.lib.file.mkOutOfStoreSymlink "/run/agenix/${name}";`.
   The symlink chain is `~/<target>` → Nix store → `/run/agenix/<name>`. OpenSSH and the other
   programs follow it and check the mode and owner of the final file.

- Chezmoi mode mapping: `private_` → 0600, `private_readonly_` → 0400,
  `private_readonly_executable_` → 0500, no attribute → 0644; `private_` directory → 0700.

| Secret file in `/run/agenix/` (owner = user)                 | Home Manager link (`target`)                       | Mode |
| ------------------------------------------------------------ | -------------------------------------------------- | ---- |
| `age/gabyx-{normal,s1,s2}-fido2-hmac.identity`               | `~/.config/age/…`                                  | 0600 |
| `bitwarden/login`                                            | `~/.config/bitwarden/login`                        | 0644 |
| `khal/nextmeeting-conf.json`                                 | `~/.config/khal/nextmeeting-conf.json`             | 0644 |
| `nix/nix.conf`                                               | `~/.config/nix/nix.conf`                           | 0600 |
| `sops/sdsc-ordes-fega-infra.agekey.age`                      | `~/.config/sops/…`                                 | 0400 |
| `sops/{sdsc-ordes-cloud-infra,gravis-infra,gravis-infra-pq}.agekey.age` | `~/.config/sops/…`                      | 0644 |
| `rbw/config.json`                                            | `~/.config/rbw/config.json`                        | 0644 |
| `restic/backup-pass`                                         | `~/.config/restic/backup-pass`                     | 0600 |
| `vdirsyncer/google{,-work}-calendar-client-{id,secret}`      | `~/.config/vdirsyncer/…`                           | 0600 |
| `yubikey/u2f_keys`                                           | `~/.config/yubikey/u2f_keys`                       | 0400 |
| `ssh/config`                                                 | `~/.ssh/config`                                    | 0600 |
| `ssh/gabyx{,_s1,_s2}_ed25519_fido2_yubikey{,.pub}`           | `~/.ssh/…`                                         | 0500 |
| `evolution/mail/filters.xml`                                 | none (Step 10)                                     | 0600 |
| `evolution/signatures/b323335702238fb3a40c30e4eb87e9a574fafdd4` | none (Step 10)                                  | 0644 |
| `evolution/sources/*.source` (12)                            | none (Step 10)                                     | 0600 |
| `goa-1.0/accounts.conf`                                      | none (Step 10)                                     | 0644 |

- Directory modes: `home.activation.secretDirectories` (before `writeBoundary`) runs
  `install -d -m 0700` for `~/.ssh`, `~/.config/sops`, `~/.config/gnupg`. Reason: Home Manager
  creates missing parent directories with mode 0755. The Evolution directories are created by
  `gabyx secret apply-evolution` (Step 10).
- Plain files: `xdg.configFile` for `khal/config`, `restic/general-excludes.txt`,
  `vdirsyncer/config`;
  `home.file.".ssh/<name>.pub"` for the 4 public SSH keys. The `README.md` files are not
  deployed.
- GnuPG: `programs.gpg = { enable = true; homedir = "${config.xdg.configHome}/gnupg"; settings = lib.mkForce { }; };`
  and `home.file."${config.xdg.configHome}/gnupg/gpg.conf".source = ../../../secrets/config/gnupg/gpg.conf;`.
  `settings = {}` stops the Home Manager gpg module from writing its own `gpg.conf`
  (`gpg.nix:312`, `mkIf (cfg.settings != { })`). Set `programs.gpg.package = pkgsUnstable.gnupg`
  to match `components/nix/nixos/yubikey.nix:129`.
- Imports `./config/activation-install-pgp.nix` and `./config/activation-install-terminfo.nix`.
- Open point (conflict with Decision 5): after Step 11, the user cannot decrypt
  `gnupg/*-private.{asc,passphrase}.age` with the host key, because the host key is root-only.
  The PGP install script (Step 6, Home Manager activation, runs as the user) then needs the
  chezmoi key, interactively. The alternative without a prompt: put the 6 files in
  `secrets-list.nix` without `target` (NixOS decrypts them to `/run/agenix/gnupg/…`,
  owner = user, 0400), and the script reads them from there. To be decided by the user before Step 6.

### Step 6: `components/nix/home/gabyx/config/activation-install-pgp.nix`

Write the exact same script, as it is, but adjust paths etc. No systemd service etc.

### Step 7: `components/nix/home/gabyx/config/activation-install-terminfo.nix`

`home.activation.installWeztermTerminfo = lib.hm.dag.entryAfter [ "writeBoundary" ]`:
if `~/.terminfo/w/wezterm` does not exist, run
`${pkgs.ncurses}/bin/tic -x -o ~/.terminfo ${inputs.wezterm}/termwiz/data/wezterm.terminfo`.
The old source file `~/.config/wezterm/wezterm.terminfo` is not in the repository any more.
Not verified: that `inputs.wezterm.outPath` is the repository root although the input URL has
`?dir=nix` (check with `nix eval --raw .#…` / `ls`, see Verification).

### Step 8: Remove chezmoi from Nix and the justfile

- `components/nix/home/gabyx/home.nix`: remove `self.homeModules.chezmoi` and the `chezmoi = {…}`
  block; add `./config-secrets.nix`.
- `git rm -r components/nix/home/chezmoi`; remove `chezmoi = …` in
  `components/nix/home/home.parts.nix:5`.
- Remove option `settings.user.chezmoi.workspace` (`components/nix/nixos/settings.nix:64`) and
  its use in `components/nix/hosts/tuxedo-pulse-14/settings.nix:6`.
- `justfile`: remove the `chezmoi` group recipes `apply-configs`,
  `apply-configs-exclude-encrypted`, `encrypt`, `decrypt`, `decrypt-edit`, `cm`, `cmn`,
  `delete-chezmoi-script-state`.
- Remove `components/gabyx-cli/pkg/cmd/nixos/config-setup.go`,
  Remove chezmoi from `tools/scripts/reset-online-accounts.sh` (not further adjustements):
  the two `.chezmoiignore` `sed` blocks and `just cm init`/`just cm apply` are replaced by one
  call `gabyx secret apply-evolution --force` (Step 10); all other lines stay.
  `components/nix/nixos/backup.nix:283,292` -> remove `~/.local/share/chezmoi`, which is this
  repository; path stays valid),
- lf mapping `gx` in `config/lf/lfrc:116` remove.

### Step 9: `remove.sh` (append a section; run once before the first `switch`)

Whole folders (content was chezmoi-managed only):

```bash
rm -rf "$HOME/.config/age"
rm -rf "$HOME/.config/bitwarden"
rm -rf "$HOME/.config/chezmoi"        # chezmoi config, state db, temporary key
rm -rf "$HOME/.config/gnupg"          # only chezmoi files; becomes the new GnuPG home
rm -rf "$HOME/.config/sops"
rm -rf "$HOME/.config/vpn"
```

Individual files (folder contains program state or files not managed by chezmoi):

```bash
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
```

Not removed: `~/.gnupg` (old keyring), `~/.ssh/known_hosts` and the non-YubiKey private keys
(not chezmoi-managed on NixOS), `~/.config/evolution/**` and `~/.config/goa-1.0/**` (no
Home Manager link; `gabyx secret apply-evolution` overwrites them on request),
`~/.config/element`, `~/.config/google-chrome` (ignored by chezmoi, contain program state),
`~/.terminfo`, `~/.local/share/chezmoi` (this repository).
Precondition: removing `~/.config/yubikey/u2f_keys` disables pam_u2f login until
the NixOS activation decrypts it again and Home Manager links it. Keep a root shell open while running `remove.sh` and `switch`.
I could not inspect the real `$HOME`: in this session `~/.config` contains none of these targets.

### Step 10: `components/gabyx-cli/pkg/cmd/secret/apply-evolution.go`

New command `gabyx secret apply-evolution`. It copies the agenix-decrypted Evolution and GNOME
Online Accounts files from `/run/agenix/{evolution,goa-1.0}` (Step 5) into
`~/.config/{evolution,goa-1.0}` and overwrites existing files. It does not decrypt anything
and has no YubiKey or Bitwarden logic. The user runs it by hand; nothing in Home Manager
calls it.

- Registration: `addApplyEvolutionCmd(secretCmd)` in `AddCmd` in `pkg/cmd/secret/secret.go`.
- Flags:
  - `--agenix-dir`, default `/run/agenix` (default `age.secretsDir` of the NixOS agenix module).
  - `--dry-run`: print source → target and mode, write nothing.
  - `--force`: do not stop if Evolution is running.
- Flow:
  1. If a process `evolution` or `evolution-source-registry` runs (`gopsutil/v4/process`,
     already in `go.mod`) and `--force` is not set, exit with an error that names
     `evolution --force-shutdown` and
     `systemctl --user stop evolution-source-registry.service`.
  2. Walk `<agenix-dir>/evolution` and `<agenix-dir>/goa-1.0` for regular files. Target =
     `~/.config/<path relative to agenix-dir>`. A missing source directory is an error
     (agenix activation did not run, or `settings.secrets.enable = false`).
  3. Create the target directories: `~/.config/evolution/{mail,signatures,sources}` with
     0700 (chezmoi `private_` directories), other directories with `os.MkdirAll(…, 0o755)`.
     Reason: agenix creates the subdirectories in `/run/agenix.d/<generation>` as root with
     `mkdir -p` (0755), so their mode cannot be copied.
  4. For each file: read the source, write to a temporary file in the target directory,
     `os.Chmod` to the permission bits of the source (`os.Stat(src).Mode().Perm()`, which
     agenix set from the `mode` in Step 5), then `os.Rename` over the target. Owner and group
     of the copy are the user and the user's group: agenix set the same owner and group on
     the source (`owner`/`group` in Step 5), and the command runs as the user. Log target and mode.
  5. At the end, log that goa-daemon reads `accounts.conf` only at start
     (log out, or `systemctl --user restart dbus-broker` as in `reset-online-accounts.sh`).
- Test `pkg/cmd/secret/apply-evolution_test.go` (testify, like
  `pkg/cmd/fileregexreplace/substitution_test.go`): in a temporary directory with a fake
  agenix tree (files with modes 0600 and 0644), the copy gives the same content and modes
  in the target tree, the Evolution subdirectories get 0700, and an existing target file is
  overwritten.
- Current file count: 12 `evolution/sources/*.source`, 1 `evolution/mail/filters.xml`,
  1 `evolution/signatures/*`, 1 `goa-1.0/accounts.conf` = 15 files.

### Step 11: Re-encrypt to the host keys (user, once, after Steps 1–10 are committed)

Today no file in `components/secrets/config` has an `ssh-ed25519` stanza (header count:
37 files with 4 `X25519` stanzas, 18 files with 1 `X25519` stanza). Without this step the
NixOS activation cannot decrypt any of the new secrets.
- In `components/nix/home/gabyx/config`:
  `RULES=./agenix-rules.nix agenix -r -i <plain chezmoi key>`, then
  `just move-all-to-secrets` (same flow as `components/nix/nixos/secrets/justfile` `renecrypt`).
- Before that, test that the chezmoi key decrypts each file
  (`age -d -i <key> <file> >/dev/null`). The 18 files with 1 stanza may be encrypted to a
  different single recipient (not verified).

## Critical files

- New: `components/nix/home/gabyx/config-secrets.nix` (Home Manager links),
  `components/nix/nixos/secrets-user.nix` (NixOS `age.secrets`),
  `components/nix/home/gabyx/config/{secrets-list.nix,agenix-rules.nix,activation-install-pgp.nix,activation-install-terminfo.nix}`,
  `migration/plan.md`, `migration/rename-secrets.sh`,
  `components/gabyx-cli/pkg/cmd/secret/{apply-evolution.go,apply-evolution_test.go}`
- Changed: `justfile`, `remove.sh`, `components/nix/home/gabyx/home.nix`,
  `components/nix/home/gabyx/secrets.nix` (agenix Home Manager import removed),
  `components/nix/nixos/secrets.nix` (imports `./secrets-user.nix`),
  `components/gabyx-cli/pkg/cmd/secret/secret.go`,
  `tools/scripts/reset-online-accounts.sh`,
  `components/nix/home/home.parts.nix`, `components/nix/nixos/settings.nix`,
  `components/nix/hosts/tuxedo-pulse-14/settings.nix`, `components/secrets/justfile`
- Reused patterns: `components/nix/nixos/nix-cache.nix:4-16` (NixOS `age.secrets` with
  `builtins.path` on a symlink), `components/nix/hosts/vm-nixbot/secrets/agenix-rules.nix`
  (rules file form), `components/nix/home/gabyx/config.nix` (`xdg.configFile`,
  `home.activation` style).

## Verification

1. Age files unchanged in Steps 1–10: before Step 1 run
   `git -C components/secrets ls-files -s '*.age' | awk '{print $2}' | sort > before`;
   after Step 1 the same command must give an identical sorted blob list
   (`diff before after`, exit code 0). `git -C components/secrets diff --cached -M --stat`
   must show only renames (`R100`).
2. Dangling symlinks: `find components/nix/home/gabyx/config -xtype l` prints nothing.
3. `just eval` and `just build` for hosts `desktop` and `tuxedo` exit 0.
   `nix eval .#nixosConfigurations.desktop.config.age.secrets --apply builtins.attrNames`
   lists the names from `secrets-list.nix` plus the existing system secrets.
   `nix eval .#nixosConfigurations.desktop.config.home-manager.users.nixos.home.file --apply builtins.attrNames`
   contains every `target` of the Step 5 table and no `.config/evolution` or `.config/goa-1.0`
   entry. `nix build .#desktop-iso` still evaluates (`secrets.enable = false`, no submodule needed).
4. `ls ${inputs.wezterm}/termwiz/data/wezterm.terminfo` via
   `nix eval --raw --impure --expr '(builtins.getFlake (toString ./.)).inputs.wezterm.outPath'`.
5. On the machine, after Step 11: run `remove.sh` (do not run that, I run that my self!), `just switch`, then
   the switch output has no `[agenix]` error;
   `stat -L -c '%a %U %n'` on every Home Manager link in the Step 5 table matches the mode
   column and shows the user as owner;
   `stat -c '%a' ~/.ssh ~/.config/sops ~/.config/gnupg` gives 700;
   `gpg --list-secret-keys F24F52A877FC8A640A836E1DF9E3B0FF9D4E7A81` succeeds with
   `GNUPGHOME=~/.config/gnupg`; `git commit -S` signs; `ssh -T git@github.com` with the
   YubiKey key works; `infocmp wezterm` succeeds. After a reboot, the same `stat` checks pass
   (agenix ran at boot before `/home` was mounted; the links are created later by
   `home-manager-<user>.service`).
6. GnuPG agent: NixOS `programs.gnupg.agent` (`components/nix/nixos/programs.nix:35`) creates
   systemd sockets for the default home directory only. With `GNUPGHOME=~/.config/gnupg`, gpg
   uses `$XDG_RUNTIME_DIR/gnupg/d.<hash>/` and starts its own agent. Not verified: that the
   pinentry setting applies to that agent. Check with `gpgconf --list-dirs agent-socket` and a
   signing test; if it fails, switch to Home Manager `services.gpg-agent`.
7. gabyx-cli: `just gabyx-cli::lint`, `just gabyx-cli::test` and `nix build .#gabyx-cli`
   exit 0 (if the vendor hash changes: `just gabyx-cli::nix-fix`).
   After `just switch`:
   `find /run/agenix/evolution /run/agenix/goa-1.0 -type f | wc -l` prints 15, and
   `find ~/.config/evolution ~/.config/goa-1.0 -lname "*agenix*"` prints nothing.
   `gabyx secret apply-evolution --dry-run` lists the 15 files. After a real run with Evolution
   stopped, `stat -c '%a %U:%G'` of each target equals that of its source in `/run/agenix`,
   the 3 Evolution subdirectories show 700, and Evolution starts with the accounts.
