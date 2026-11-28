# Agenix setup for the VM.
# The secrets are in `./secrets` and the encryption rules
# in `./secrets/agenix-rules.nix`.
{ lib, ... }:
{
  # The VM has no `/persist` (see the `secrets` module),
  # decrypt with the SSH host key instead.
  age.identityPaths = lib.mkForce [ "/etc/ssh/ssh_host_ed25519_key" ];
}
