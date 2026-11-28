# vm-nixbot

QEMU VM with a Nix CI and binary cache:

```mermaid
flowchart LR
  github[GitHub App] -->|webhook| nixbot
  nixbot -->|"grpc (mTLS)"| daemon[nix-grpc-daemon]
  daemon -->|push| niks3
  niks3 -->|S3| rustfs
```

| Service          | Folder             | Purpose                                                                       |
| ---------------- | ------------------ | ----------------------------------------------------------------------------- |
| `nixbot`         | `./nixbot`         | Nix CI, receives GitHub webhooks, evaluates, reports check runs.              |
| `nix-grpc-store` | `./nix-grpc-store` | Build store of `nixbot`: builds in the VM's `nix-daemon`, pushes to `niks3`.  |
| `niks3`          | `./niks3`          | Binary cache server, serves the cache from the bucket.                        |
| `rustfs`         | `./rustfs`         | S3 object storage, holds the bucket `niks3`.                                  |
| `tailscale`      | `./tailscale`      | Joins the tailnet, publishes the webhook (and optionally the UI) over Funnel. |
| `openssh`        | `./openssh`        | SSH login for the main user.                                                  |

Start the VM with `just start --host vm-nixbot`. Do not use `--fresh` after the
first setup: it deletes the disk and with it the SSH host key which decrypts the
secrets.

## How `nixbot` builds

`nixbot` does not build itself. It starts `nix` processes and points them at the
build store `grpc://127.0.0.1:50051` (`services.nixbot.buildStore.url`):

1. `nix-eval-jobs` (in a bubblewrap sandbox) evaluates `checks` of the
   repository (`attribute` in the repository's `nixbot.toml`). It queries the
   build store for cached outputs (`--check-cache-status`).

2. `nix build --store grpc://… --eval-store auto <drv>` copies each derivation
   closure to the store and asks it to build.

3. `nix-grpc-daemon` forwards to the VM's `nix-daemon`, which uses existing
   outputs, substitutes from `niks3` or cache.nixos.org, or builds.

4. `nix-grpc-daemon` pushes the outputs to `niks3`
   (`services.nix-grpc-daemon.niks3`).

`nixbot` builds the default branch (`main`) and pull requests. Pushes to other
branches are built only if they match `build_branches` in the `nixbot.toml` of
the default branch or `services.nixbot.branches.<name>.matchGlob`.

## Endpoints

### Public and Tailnet (Tailscale)

The switch `vm-nixbot.publicWebhookOnly` (`./settings.nix`, currently `true`)
decides what Tailscale Funnel publishes. Funnel terminates TLS in `tailscaled`
and proxies to `nginx` on `http://127.0.0.1:80` in the VM. Base host:
`nixbot.impala-butterfly.ts.net` (`hostName` and `tailnet` in
`./tailscale/tailnet.nix`).

`publicWebhookOnly = true`:

| URL                                                                | Reachable from | Content                              |
| ------------------------------------------------------------------ | -------------- | ------------------------------------ |
| `https://nixbot.impala-butterfly.ts.net/webhooks/github`           | internet       | GitHub App webhook (only this path). |
| `https://nixbot.impala-butterfly.ts.net:8443/`                     | tailnet        | `nixbot` web UI.                     |
| `https://nixbot.impala-butterfly.ts.net:8443/auth/github/callback` | tailnet        | Login callback.                      |

`publicWebhookOnly = false`: all paths are public on
`https://nixbot.impala-butterfly.ts.net` (port 443), including `/`,
`/webhooks/github`, the legacy `/change_hook/github` and
`/auth/github/callback`.

The GitHub App must match the switch:

| GitHub App field | `true`                                                             | `false`                                                       |
| ---------------- | ------------------------------------------------------------------ | ------------------------------------------------------------- |
| Homepage URL     | `https://nixbot.impala-butterfly.ts.net:8443`                      | `https://nixbot.impala-butterfly.ts.net`                      |
| Callback URL     | `https://nixbot.impala-butterfly.ts.net:8443/auth/github/callback` | `https://nixbot.impala-butterfly.ts.net/auth/github/callback` |
| Webhook URL      | `https://nixbot.impala-butterfly.ts.net/webhooks/github`           | same                                                          |

The GitHub login works only over these URLs, not over `127.0.0.1:8081`: `nixbot`
builds the callback URL from `services.nixbot.domain`, and the login state
cookie is bound to that host. With `true`, check run links on GitHub point to
`:8443` and open only on tailnet devices.

### Host (QEMU port forwards, bound to `127.0.0.1` on the host)

| Host address            | VM port | Service                                   |
| ----------------------- | ------- | ----------------------------------------- |
| `http://127.0.0.1:8081` | 80      | `nixbot` web UI (`nginx`), without login. |
| `127.0.0.1:60023`       | 22      | SSH: `ssh -p 60023 nixos@127.0.0.1`.      |
| `http://127.0.0.1:5751` | 5751    | `niks3` server and binary cache.          |
| `http://127.0.0.1:9001` | 9001    | `rustfs` web console.                     |

### Tailnet Ports of the VM

The VM firewall opens the forwarded ports (TCP 22, 80, 5751, 9001) only on the
QEMU interface `eth0` (`./qemu.nix`), so only the host reaches them. On
`tailscale0` the firewall opens nothing. Only UDP 41641 (Tailscale direct
connections) is open on all interfaces. Funnel (443) and Serve (8443) are
handled by `tailscaled` itself and work without a firewall opening.

From the tailnet, only `https://nixbot.impala-butterfly.ts.net:8443` (with
`publicWebhookOnly = true`) is reachable, if the tailnet policy grants it (see
[Security](#security)).

### VM internal

| Address                  | Service           | Description                                                                                            |
| ------------------------ | ----------------- | ------------------------------------------------------------------------------------------------------ |
| `/run/nixbot/web.sock`   | `nixbot`          | HTTP socket of `nixbot`, proxied by `nginx` on port 80.                                                |
| `grpc://127.0.0.1:50051` | `nix-grpc-daemon` | Build store of `nixbot`, loopback only, mTLS (see [Authentication](#authentication-between-services)). |
| `http://127.0.0.1:5751`  | `niks3`           | Server API and cache (`0.0.0.0:5751`).                                                                 |
| `http://127.0.0.1:9000`  | `rustfs`          | S3 API (`0.0.0.0:9000`), port not opened in the firewall.                                              |
| `http://127.0.0.1:9001`  | `rustfs`          | Web console (`0.0.0.0:9001`).                                                                          |
| `/run/postgresql`        | `postgresql`      | Databases `nixbot` and `niks3`, peer authentication.                                                   |

### `niks3` paths (port 5751)

| Path                                                     | Access              | Description                                               |
| -------------------------------------------------------- | ------------------- | --------------------------------------------------------- |
| `/nix-cache-info`, `/<hash>.narinfo`, `/nar/…`, `/log/…` | public (read proxy) | Binary cache, use as substituter `http://127.0.0.1:5751`. |
| `/health`, `/healthz`, `/readyz`                         | public              | Health and readiness checks.                              |
| `/api/cache-config`, `/api/cache-stats`                  | public              | Cache configuration and statistics.                       |
| `/api/…` (pushes, closures, pins, gc)                    | `niks3-api-token`   | Upload and management API.                                |

The cache is signed with `niks3-signing-key` from `./secrets/public-keys.nix`.
Add it to `trusted-public-keys` on clients.

## Authentication Between Services

| Client → server                    | Method                                                                                                  |
| ---------------------------------- | ------------------------------------------------------------------------------------------------------- |
| GitHub → `nixbot`                  | HMAC-SHA256 signature of each webhook with `nixbot-github-webhook-secret`; wrong signature gives `403`. |
| browser → `nixbot`                 | GitHub OAuth login (`nixbot-github-oauth-secret`); `github:gabyx` is admin.                             |
| `nixbot` → GitHub                  | GitHub App JWT signed with `nixbot-github-app-key`.                                                     |
| `nixbot` `nix` → `nix-grpc-daemon` | mTLS: client certificate `CN=nixbot`, the daemon allows only this CN (role `write`).                    |
| `nix-grpc-daemon` → `niks3`        | Bearer token `niks3-api-token`.                                                                         |
| `niks3` → `rustfs`                 | S3 credentials `rustfs-access-key` / `rustfs-secret-key`.                                               |

### Mutual TLS (mTLS) of the Build Store

All three certificates are in `./secrets/public-keys.nix`, signed by a CA whose
private key is deleted after generation:

| Certificate                                   | Used by                                            | Option / URL parameter         |
| --------------------------------------------- | -------------------------------------------------- | ------------------------------ |
| CA (`nix-grpc-store-ca-cert`)                 | daemon checks the client, client checks the server | `tls.clientCaFile`, `ca-cert=` |
| server (`CN=nix-grpc-daemon`, `IP:127.0.0.1`) | daemon                                             | `tls.certFile` + `tls.keyFile` |
| client (`CN=nixbot`)                          | `nixbot`'s `nix-eval-jobs` and `nix build`         | `client-cert=` + `client-key=` |

The client key is copied by agenix to `/etc/ssl/nix-grpc-store/client.key`
(owner `nixbot`, mode `0400`, not a symlink), because `nixbot`'s eval sandbox
mounts `/etc/ssl` but not `/run/agenix` (`SANDBOX_ETC_PATHS` in `nixbot`'s
`nix_eval.py`). A `nixbot` version which stops mounting `/etc/ssl` breaks the
evaluation with a TLS error.

## Secrets

Secrets are in `./secrets/<service>-<subname>.age`, encrypted for the recipients
in `./secrets/agenix-rules.nix` (the `chezmoi` age key and the VM host key
`hostvm-nixbot`), and decrypted at boot with `/etc/ssh/ssh_host_ed25519_key`.
Public keys and certificates are in `./secrets/public-keys.nix`.

| Secret                         | Owner in the VM            | Used by                                                         | Source            |
| ------------------------------ | -------------------------- | --------------------------------------------------------------- | ----------------- |
| `nixbot-github-app-key`        | root                       | `nixbot` (`LoadCredential`)                                     | GitHub App        |
| `nixbot-github-webhook-secret` | root                       | `nixbot`; same value in the GitHub App settings                 | generated         |
| `nixbot-github-oauth-secret`   | root                       | `nixbot` (`LoadCredential`)                                     | GitHub App        |
| `nix-grpc-store-server-key`    | `nix-grpc-daemon`          | `nix-grpc-daemon` (`tls.keyFile`)                               | generated         |
| `nix-grpc-store-client-key`    | `nixbot`                   | `nixbot`'s `nix` processes                                      | generated         |
| `niks3-api-token`              | `niks3`, `nix-grpc-daemon` | `niks3` (`apiTokenFile`), `nix-grpc-daemon` (`niks3.tokenFile`) | generated         |
| `niks3-signing-key`            | `niks3`                    | `niks3` (`signKeyFiles`)                                        | generated         |
| `rustfs-access-key`            | `niks3`                    | `rustfs` (`LoadCredential`), `niks3`, `rustfs-setup`            | generated         |
| `rustfs-secret-key`            | `niks3`                    | `rustfs` (`LoadCredential`), `niks3`, `rustfs-setup`            | generated         |
| `tailscale-auth-key`           | root                       | `tailscaled-autoconnect`                                        | Tailscale console |

### Generate

```sh
nix run .#vm-nixbot-generate-secrets -- --help
nix run .#vm-nixbot-generate-secrets -- \
  --github-app-key ~/Downloads/<app>.private-key.pem \
  --github-oauth-secret --tailscale-auth-key
```

The script skips existing `.age` files unless `--force` is given, prints the
webhook secret once (enter it in the GitHub App), and writes
`./secrets/public-keys.nix`. The two `nix-grpc-store-*-key` files and the three
certificates are always generated together.

### Re-encrypt for a new VM host key

After the first boot, or after `--fresh`:

```sh
ssh-keyscan -p 60023 -t ed25519 127.0.0.1 2>/dev/null | cut -d' ' -f2-3
# > set `hostvm-nixbot` in ./secrets/agenix-rules.nix to the printed key.
```

## Security

- **Internet:** with `publicWebhookOnly = true` only `/webhooks/github` is
  public; requests without a valid signature are rejected.

- **Pull requests:** `nixbot` builds pull requests in the VM (Nix sandbox).
  `services.nixbot.prapproval.enable` (on) holds pull requests of untrusted
  authors for approval.

- **Tailnet policy:** the default grant
  `{"src": ["*"], "dst": ["*"], "ip": ["*"]}` lets the VM connect to every
  device in the tailnet. Restrict it, so that only your devices reach the VM and
  the VM reaches nothing:

  ```jsonc
  "grants": [
      {"src": ["autogroup:member"], "dst": ["autogroup:member"], "ip": ["*"]},
      {"src": ["autogroup:member"], "dst": ["tag:nixbot"], "ip": ["tcp:8443"]},
  ],
  ```

- **Your devices in the tailnet:** use `--shields-up` (set by
  `components/nix/nixos/vpn.nix`), which rejects incoming tailnet connections.
