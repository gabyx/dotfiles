{ ... }:
{
  networking.hostName = "vm-nixbot";

  settings = {
    root.profile = "home-vm";
    user.profile = "home-vm";

    # Secrets are decrypted with agenix (see `./secrets.nix`).
    secrets.enable = true;
  };

  # Publish only the GitHub webhook over Funnel (see `./tailscale`).
  vm-nixbot.publicWebhookOnly = true;
}
