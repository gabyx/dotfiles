# Rustfs: S3-compatible object storage which holds the niks3 bucket.
# Modelled after the rustfs setup in the NixOS test of https://github.com/Mic92/niks3.
# S3 API on port 9000 (VM only), console on port 9001.
{
  config,
  lib,
  pkgs,
  pkgsUnstable,
  ...
}:
let
  # Not in `nixos-26.05`.
  package = pkgsUnstable.rustfs;
  bucket = "niks3";
  stateDir = "/var/lib/rustfs";

  inherit (config.age.secrets) rustfs-access-key rustfs-secret-key;
in
{
  # Niks3 reads the same credentials, hence owned by `niks3`.
  # Rustfs reads them over `LoadCredential` as root.
  age.secrets.rustfs-access-key = {
    file = ../secrets/rustfs-access-key.age;
    owner = config.services.niks3.user;
    mode = "0400";
  };
  age.secrets.rustfs-secret-key = {
    file = ../secrets/rustfs-secret-key.age;
    owner = config.services.niks3.user;
    mode = "0400";
  };

  systemd.services.rustfs = {
    description = "Rustfs S3 object storage";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];

    environment = {
      RUSTFS_ADDRESS = "0.0.0.0:9000";
      RUSTFS_CONSOLE_ENABLE = "true";
      RUSTFS_CONSOLE_ADDRESS = "0.0.0.0:9001";
      RUSTFS_ACCESS_KEY_FILE = "%d/access-key";
      RUSTFS_SECRET_KEY_FILE = "%d/secret-key";
    };

    serviceConfig = {
      ExecStart = "${lib.getExe package} server ${stateDir}";
      DynamicUser = true;
      StateDirectory = "rustfs";
      LoadCredential = [
        "access-key:${rustfs-access-key.path}"
        "secret-key:${rustfs-secret-key.path}"
      ];
      Restart = "on-failure";
    };
  };

  # Create the niks3 bucket.
  systemd.services.rustfs-setup = {
    description = "Create the niks3 bucket in rustfs";
    wantedBy = [ "multi-user.target" ];
    requires = [ "rustfs.service" ];
    after = [ "rustfs.service" ];
    before = [ "niks3.service" ];
    requiredBy = [ "niks3.service" ];

    path = [ pkgs.s5cmd ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      DynamicUser = true;
      LoadCredential = [
        "access-key:${rustfs-access-key.path}"
        "secret-key:${rustfs-secret-key.path}"
      ];
    };

    script = ''
      AWS_ACCESS_KEY_ID="$(cat "$CREDENTIALS_DIRECTORY/access-key")"
      AWS_SECRET_ACCESS_KEY="$(cat "$CREDENTIALS_DIRECTORY/secret-key")"
      export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
      export S3_ENDPOINT_URL="http://127.0.0.1:9000"

      # Wait until the S3 API answers.
      for _ in $(seq 1 60); do
        s5cmd ls >/dev/null 2>&1 && break
        sleep 1
      done

      if ! s5cmd ls "s3://${bucket}" >/dev/null 2>&1; then
        s5cmd mb "s3://${bucket}"
      fi
    '';
  };

}
