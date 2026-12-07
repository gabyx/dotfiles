{ pkgs, ... }: {
  security.tpm2 = {
    enable = true;
    pkcs11.enable = false; # Not needed for LUKS.
    # Sets TPM2TOOLS_TCTI=device:/dev/tpmrm0 and TPM2_PKCS11_TCTI=... for
    # login sessions. Optional, see "TCTI" below.
    tctiEnvironment.enable = true;
  };

  environment.systemPackages = [ pkgs.tpm2-tools ];
}
