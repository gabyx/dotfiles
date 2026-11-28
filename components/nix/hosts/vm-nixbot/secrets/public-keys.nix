# Public keys of the services of the `vm-nixbot` host.
# Read by the service modules.
# This file is written by `nix run .#vm-nixbot-generate-secrets`.
{
  # Niks3 cache signing key: the public key of `./niks3-signing-key.age`.
  niks3-signing-key = "niks3-vm:4GLuDKwoWpd29J3Nwshx/7TB47nn11+jH0G8Q93GVHI=";

  # Nix-grpc-store mTLS: CA certificate which signed the server and client certificates.
  nix-grpc-store-ca-cert = ''
    -----BEGIN CERTIFICATE-----
    MIIBnDCCAUOgAwIBAgIUWe7CNG/WAVE6NY/8B16xE0Er3RAwCgYIKoZIzj0EAwIw
    HDEaMBgGA1UEAwwRbml4LWdycGMtc3RvcmUgQ0EwHhcNMjYxMTI4MjAzMDU4WhcN
    MzYxMTI1MjAzMDU4WjAcMRowGAYDVQQDDBFuaXgtZ3JwYy1zdG9yZSBDQTBZMBMG
    ByqGSM49AgEGCCqGSM49AwEHA0IABHaGQ7fl/CHs7MjPGTGVsnxBJ34lffTmy0oy
    YO6VwU/4XmOTIverqi43svv663exCWF7Q9dULBAdBFka8TQxnuOjYzBhMB0GA1Ud
    DgQWBBSrwXxlwdlbEg/DW+ffyaItMMkjdTAfBgNVHSMEGDAWgBSrwXxlwdlbEg/D
    W+ffyaItMMkjdTAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIBBjAKBggq
    hkjOPQQDAgNHADBEAiBMlq90dmKBcQXj+x3QUmy8rVO+hR2U/2VR3J1JcBd8JAIg
    GozveK7pJvVp6AR13HMYXt28r+Y4miAzudAtx9KRpc4=
    -----END CERTIFICATE-----
  '';

  # Nix-grpc-store mTLS: server certificate (CN=nix-grpc-daemon, SAN 127.0.0.1)
  # of `./nix-grpc-store-server-key.age`.
  nix-grpc-store-server-cert = ''
    -----BEGIN CERTIFICATE-----
    MIIByjCCAXGgAwIBAgIUGUnTAxvDDWVjPOSbhan5LQi2dH4wCgYIKoZIzj0EAwIw
    HDEaMBgGA1UEAwwRbml4LWdycGMtc3RvcmUgQ0EwHhcNMjYxMTI4MjAzMDU4WhcN
    MzYxMTI1MjAzMDU4WjAaMRgwFgYDVQQDDA9uaXgtZ3JwYy1kYWVtb24wWTATBgcq
    hkjOPQIBBggqhkjOPQMBBwNCAAQ5qPkzlC/bRjvbNy4LcgWY7z5jcaoy/Xmb4OnT
    10iJ0QRw/KjiMEPln9Vc+oHPDzof7UyruqG0UyjN+t7DdF1Qo4GSMIGPMB0GA1Ud
    DgQWBBQ7GS92wZokQtVn0ERMvD4V5mDX9TAfBgNVHSMEGDAWgBSrwXxlwdlbEg/D
    W+ffyaItMMkjdTAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUE
    DDAKBggrBgEFBQcDATAaBgNVHREEEzARhwR/AAABgglsb2NhbGhvc3QwCgYIKoZI
    zj0EAwIDRwAwRAIgVnkcjPFsQ4p1RvPqtriFII9awPz6uV5H085O+glmSUgCIET8
    DgCDAUnVDYvt9VRZbVsirPf5otui8zlspdKtJ1vp
    -----END CERTIFICATE-----
  '';

  # Nix-grpc-store mTLS: client certificate (CN=nixbot) of `./nix-grpc-store-client-key.age`.
  nix-grpc-store-client-cert = ''
    -----BEGIN CERTIFICATE-----
    MIIBpDCCAUqgAwIBAgIUPLypTARcGui2CEd7sWLVsx/7zB0wCgYIKoZIzj0EAwIw
    HDEaMBgGA1UEAwwRbml4LWdycGMtc3RvcmUgQ0EwHhcNMjYxMTI4MjAzMDU4WhcN
    MzYxMTI1MjAzMDU4WjARMQ8wDQYDVQQDDAZuaXhib3QwWTATBgcqhkjOPQIBBggq
    hkjOPQMBBwNCAAR+UCrYkLJK07tJTjPTsjGHSZqZEMQkcpOtGWiUFzJPf3ghWqf8
    IMdJI3QtD8QN+TIafkl7E28E391Xt+29uWfjo3UwczAdBgNVHQ4EFgQUgFZpREnd
    QxsNoPoPrQJNcC1MisIwHwYDVR0jBBgwFoAUq8F8ZcHZWxIPw1vn38miLTDJI3Uw
    DAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUH
    AwIwCgYIKoZIzj0EAwIDSAAwRQIhAIbyZUtn4wWfXBL80uFbHM8LmdzVBZMCbXn1
    q1VmDFm4AiBoo5FmbKJ/6LWQbOrxLAnphszZ/9mH5iCVerq5DZdBCw==
    -----END CERTIFICATE-----
  '';
}
