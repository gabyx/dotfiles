# Tailscale: joins the tailnet and publishes nginx (port 80, nixbot) over
# Tailscale Funnel on `https://<hostName>.<tailnet>` (see `./tailnet.nix`).
# GitHub delivers the nixbot webhooks to this URL.
# Needs in the tailnet policy the tag `tag:nixbot` with the `funnel` node attribute.
#
# With `vm-nixbot.publicWebhookOnly`:
#  - Port 443 (Funnel, public): only `/webhooks/github`.
#  - Port 8443 (tailnet only): the whole nixbot web UI, including the login.
{
  config,
  lib,
  ...
}:
let
  inherit (import ./tailnet.nix) hostName;
  cfg = config.services.tailscale;
  tailscale = lib.getExe cfg.package;
in
{
  options.vm-nixbot.publicWebhookOnly = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      Publish only `/webhooks/github` over Funnel (port 443) and serve the
      nixbot web UI on port 8443 to the tailnet only.
      If `false`, Funnel publishes the whole nixbot web UI on port 443.
    '';
  };

  config = {
    # Read by `tailscaled-autoconnect` as root.
    age.secrets.tailscale-auth-key = {
      file = ../secrets/tailscale-auth-key.age;
      mode = "0400";
    };

    services.tailscale = {
      enable = true;
      # UDP port for direct connections.
      openFirewall = true;

      authKeyFile = config.age.secrets.tailscale-auth-key.path;
      extraUpFlags = [
        "--hostname=${hostName}"
        "--advertise-tags=tag:nixbot"
      ];
    };

    # Publish nginx over Funnel/Serve.
    # The configuration is stored in the tailscaled state, hence it is reset
    # and set again on every start to follow `vm-nixbot.publicWebhookOnly`.
    systemd.services.tailscale-funnel = {
      description = "Publish nixbot over Tailscale Funnel";
      wantedBy = [ "multi-user.target" ];
      requires = [ "tailscaled-autoconnect.service" ];
      after = [
        "tailscaled-autoconnect.service"
        "nginx.service"
      ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };

      script = ''
        ${tailscale} serve reset
      ''
      + (
        if config.vm-nixbot.publicWebhookOnly then
          ''
            # Public: only the GitHub webhook.
            ${tailscale} funnel --bg --set-path /webhooks/github http://127.0.0.1:80/webhooks/github
            # Tailnet only: the web UI.
            ${tailscale} serve --bg --https=8443 http://127.0.0.1:80
          ''
        else
          ''
            # Public: the whole web UI.
            ${tailscale} funnel --bg 80
          ''
      );
    };
  };
}
