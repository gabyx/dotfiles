<h1 align="center">
    <img src="https://raw.githubusercontent.com/NixOS/nixos-artwork/4c449b822779d9f3fca2e0eed36c95b07d623fd9/ng/out/nix.svg" style="margin-left: 20pt; width: 150px" align="center"/>
    <span style="width:100px;display:inline-block;">+</span>
    <img src="components/config/docs/logo.svg" style="margin-left: 20pt; width:150px" align="center"/>
    <br>
    <br>
    Gabyx's Dotfiles & <br>NixOS Configuration
    <br>
</h1>

<p align="center">
<a href="./LICENSE"><img src="https://img.shields.io/badge/license-GPL-3.svg" alt="License"></a>
<a href="https://www.buymeacoffee.com/gabyx" target="_blank"><img src="https://www.buymeacoffee.com/assets/img/custom_images/orange_img.png" alt="Buy Me A Coffee" style="height: 20px !important;width: 87px;" ></a>
<a href="https://github.com/gabyx/dotfiles"><img src="https://img.shields.io/github/stars/gabyx/dotfiles?style=social" alt="Give me a Star"></a>
</p>

These are my dotfiles and [NixOS](components/nix) configurations for Desktop
and VM. All configuration files are deployed with
[Home Manager](https://github.com/nix-community/home-manager).

![Screenshot](./docs/nixos/docs/screenshot.png)

| Program                     | Name                                                                                                                                              |
| :-------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------ |
| Linux Distribution          | [NixOS](https://www.nixos.org/)                                                                                                                   |
| Window Manager              | [sway](https://github.com/swaywm/sway)                                                                                                            |
| Bar                         | [waybar](https://github.com/Alexays/Waybar)                                                                                                       |
| Wallpaper Setter            | [sway](https://github.com/swaywm/sway)                                                                                                            |
| Program Launcher & Menus    | [rofi](https://github.com/DaveDavenport/rofi)                                                                                                     |
| Clipboard                   | [copyq](https://hluk.github.io/CopyQ/) with special password ignore command                                                                       |
| Screenshot                  | [grimshot](https://search.nixos.org/packages?channel=23.05&show=sway-contrib.grimshot&from=0&size=50&sort=relevance&type=packages&query=grimshot) |
| Colorpicking                | [hyprpick](https://github.com/hyprwm/hyprpicker) and [gcolor3](https://gitlab.gnome.org/World/gcolor3)                                            |
| Nightshifting               | [gammastep](https://gitlab.com/chinstrap/gammastep)                                                                                               |
| Notification                | [swaync](https://github.com/ErikReider/SwayNotificationCenter)                                                                                    |
| Calendar and Meeting Status | [vdirsyncer](https://vdirsyncer.pimutils.org/en/stable) and [khal](https://khal.readthedocs.io/en/latest/)                                        |
| Browser                     | [Zen](https://zen-browser.app/)                                                                                                                   |
| Editor                      | [Nvim](https://neovim.io/) with [nvf](https://nvf.notashelf.dev/)                                                                                 |
| Normal Font                 | [NotoSans Nerd Font](https://www.nerdfonts.com/)                                                                                                  |
| Editor/Terminal Font        | [JetBrainsMono Nerd Font](https://www.jetbrains.com/lp/mono)                                                                                      |
| Shell                       | [zsh](https://www.zsh.org/)                                                                                                                       |
| Terminal Emulator           | [wezterm](https://wezfurlong.org) [kitty](https://sw.kovidgoyal.net/kitty)                                                                        |

## NixOS Configurations

See the [documentation](docs/nixos/README.md) to learn how to install NixOS on
to your system or in a VM.

## Configuration Files

Home Manager installs the configuration files in
[`components/nix/home/gabyx/config`](components/nix/home/gabyx/config) (see
[`config.nix`](components/nix/home/gabyx/config.nix)) with `just switch`.

### Secrets

The secrets are `age`-encrypted files in the submodule
[`components/secrets`](components/secrets). The `.age` files in
`components/nix/home/gabyx/config` are symlinks into this submodule.

- The NixOS agenix module decrypts the secrets in
  [`secrets-list.nix`](components/nix/home/gabyx/config/secrets-list.nix) with
  the host key `/persist/etc/ssh/host-ed25519` to `/run/agenix/<name>` (owner:
  the user, see
  [`secrets-user.nix`](components/nix/nixos/secrets-user.nix)).
- Home Manager links them into `$HOME` (see
  [`config-secrets.nix`](components/nix/home/gabyx/config-secrets.nix)).

The recipients of each secret are in
[`agenix-rules.nix`](components/nix/home/gabyx/config/agenix-rules.nix). To
edit a secret and to re-encrypt all secrets use (in `components/secrets`):

```shell
just edit ssh/config.age
just re-encrypt
```

Both recipes get the main `age` key with `gabyx secret get` (Bitwarden or
prompt, cached with the Yubikey `YUBIKEY_NAME` in
`~/.config/agenix/identity.<yubikey>.age-fido`), run `agenix` and then
`just move-all-to-secrets`, which moves the edited files into the submodule and
recreates the symlinks.

### Encryption Key

The main `age` key is the passphrase-encrypted file
[`chezmoi/key.age`](components/nix/home/gabyx/config/chezmoi/key.age), which
was generated with:

```shell
age-keygen > key
age-keygen | tee | age -e --armor > key.age && rm key
```

where the printed private key `P` acts as the passphrase to decrypt `key.age`.
The file is encoded in human-readable PEM format (`--armor`). Its public key is
a recipient of all secrets.

### GnuPG

Home Manager links the age-encrypted PGP keys into `~/.config/gnupg` (the GnuPG
home directory). Import them once into the keyring with:

```shell
gabyx gnupg install
```

### Yubikey

Generate new FIDO2 SSH key, plug it and run:

```bash
ssh-keygen -t ed25519-sk -O resident -O verify-required -C "openssh"
ykman fido credentials list
```

Generate an `age` identity for `normal`,`s1`, `s2` Yubikeys for the
`age-plugin-fido2-hmac`. Useful for `gabyx secret get`.

```bash
cd components/nix/home/gabyx/config
age-plugin-fido2-hmac -g | RULES=./agenix-rules.nix agenix -e age/gabyx-s1-fido2-hmac.identity.age
just move-all-to-secrets
```

The identity file needs a rule in `agenix-rules.nix` and an entry in
`secrets-list.nix`.

Get a scecret from bitwarden or prompt and encrypt it with Yubikey to `--file`
(e.g. the main `age` key):

```bash
gabyx secret get -y s1 -p "Enter the secret:" --file /tmp/key
```

which produces `/tmp/key.s1.age-fido`.

Adjust the `~/.config/yubikey/u2f_keys` file by generating the universal
two-factor key with (adjust the right keys! in the file, needs to be one line
for user `nixos`):

```bash
sudo pamu2fcfg -u nixos >> ~/.config/yubikey/u2f_keys
```

### Element Desktop

Sometimes it does not start due to credential backend changes (?). Specify
`element-desktop --password-store="gnome-libsecret"` once, which should fix
that.

### Mail & Calendar

I am using `gnome-online-accounts` because they work flawlessly for a various of
different providers (`google`, `Exchange`). The mail/calendar client `evolution`
is really good and has a very nice user-experience also with PGP etc. It is
honestly better than `thunderbird` and integrates better into the system and
also from a security perspective (does not contain a browser etc.).

Automated setup of these online accounts apparently works but is still a bit
brittle. It is crucial to follow the below steps.

#### Automated Setup

Setting up the accounts happens with the two folders:

- `~/.config/goa-1.0`
- `~/.config/evolution/sources`

Skip to step 3 on a fresh system.

1. Check that there are no online accounts already setup:

   ```shell
   XDG_CURRENT_DESKTOP=GNOME gnome-control-center
   ```

   **Check tab `Online Accounts`.**

1. Make sure you do not have anything in your login keyring with a name starting
   with `GOA`. Check `seahorse`. Should be automatically true if no _online
   accounts_ are setup.

1. Kill all `evolution` processes: `evolution --force-shutdown`.

1. Delete all evolution settings and state:

   Stop also the services for `evolution`:

   ```shell
   systemctl --user stop evolution-addressbook-factory.service
   systemctl --user stop evolution-calendar-factory.service
   systemctl --user stop evolution-source-registry.service
   systemctl --user daemon-reload
   ```

   ```shell
   rm -rf ~/.config/evolution
   rm -rf ~/.local/share/evolution
   ```

1. Copy the two folders `~/.config/goa-1.0` and `~/.config/evolution` from the
   decrypted secrets in `/run/agenix` with:

   ```shell
   gabyx secret apply-evolution

   find ~/.config/evolution/sources -type f -name "*.source" | \
      xargs -I {} sed -i -E "s@NeedsInitialSetup=false@NeedsInitialSetup=true@" {}
   ```

1. Restart the `dbus` service, as it controls the
   [`goa-daemon`](https://manpages.ubuntu.com/manpages/bionic/man8/goa-daemon.8.html).
   Since we are using `dbus-broker` which exposes all `dbus` services as
   `systemd` services we can restart it together with the `evolution` services
   which might still be running.

   ```shell
   systemctl --user restart dbus-broker
   ```

   **This should log you out and then login again.**

   Only resetting with
   `systemctl --user restart dbus-:1.1-org.gnome.OnlineAccounts@0.service` or
   just login out did not work.

1. Stop any evolution already running after login.

   ```shell
   evolution --force-shutdown
   systemctl --user stop evolution-addressbook-factory.service
   systemctl --user stop evolution-calendar-factory.service
   systemctl --user stop evolution-source-registry.service
   ```

1. Now provide credentials to the online accounts in `gnome-control-center`:

   ```shell
   XDG_CURRENT_DESKTOP=GNOME gnome-control-center
   ```

1. Check `mail.nix` for adjustments in the `dconf` settings GUID strings.

1. Start `evolution` and you should see now all accounts be connected and
   working. If `evolution` starts up without having picked up the accounts, you
   probably need another `dbus` restart above or logout or complete `restart`.

#### Calendar Syncing for NextMeeting Script

The command `gabyx waybar next-meeting`
([`next-meeting.go`](./components/gabyx-cli/pkg/cmd/waybar/next-meeting.go))
uses `khal` to read the synced calendar entries with `vdirsyncer` which runs
periodically.

It syncs google calendar and also the Outlook calendar over `davmail`. Davmail
will popup a window for the OAuth authentication if the token is not there.

#### Troubleshooting

- When I log out and in again, evolution gets sometimes really stuck in
  authentication and what helps is to do

  ```shell
     systemctl --user restart dbus-broker
  ```

- When `vdirsyncer sync` fails you can get the offending calendar entries by
  doing:

  ```shell
     curl -u "$user:$password" http://localhost:1080/users/gabriel.nuetzi@sdsc.ethz.ch/calendar/<file-path>
  ```

  or delete it with

  ```shell
     curl -u "$user:$password" -X DELETE http://localhost:1080/users/gabriel.nuetzi@sdsc.ethz.ch/calendar/<file-path>
  ```

  which resolves duplicate items issues.

## Todo

### OS

- [x] Upgrade to 26.11
  - [x] Remove `age-plugin-` own vendors.
- [ ] Hardening: <https://gitlab.com/cmdoret/homelab/-/merge_requests/11>

### NVIM

- [ ] Remove old nvim builds.
  - [x] Deprecated it and removed from Nix.
- [x] Check if appName is upstreamed.
- [ ] Check how to disable qf buffer appearing in tab.
- [ ] Make autocommands in config.lua into nvf setup.
- [ ] Check if nvim-lint is usable.
