# Niks3: S3-backed Nix binary cache (https://github.com/Mic92/niks3).
# The bucket is stored in rustfs (see `../rustfs`).
# The server and the cache (read proxy) are reachable on the host at `http://localhost:5751`.
{
  inputs,
  config,
  ...
}:
let
  url = "http://localhost:5751";
  owner = config.services.niks3.user;
in
{
  imports = [ inputs.vm-nixbot-niks3.nixosModules.niks3 ];

  age.secrets.niks3-api-token = {
    file = ../secrets/niks3-api-token.age;
    inherit owner;
    mode = "0400";
  };
  age.secrets.niks3-signing-key = {
    file = ../secrets/niks3-signing-key.age;
    inherit owner;
    mode = "0400";
  };

  services.niks3 = {
    enable = true;
    httpAddr = "0.0.0.0:5751";

    s3 = {
      endpoint = "127.0.0.1:9000";
      bucket = "niks3";
      useSSL = false;
      bucketLookup = "path";
      accessKeyFile = config.age.secrets.rustfs-access-key.path;
      secretKeyFile = config.age.secrets.rustfs-secret-key.path;
    };

    apiTokenFile = config.age.secrets.niks3-api-token.path;
    signKeyFiles = [ config.age.secrets.niks3-signing-key.path ];

    # Serve the cache from niks3 itself, since the bucket is private.
    # otherwise clients would need to go to S3 directly.
    readProxy.enable = true;
    cacheUrl = url;
    serverUrl = url;
  };

}
