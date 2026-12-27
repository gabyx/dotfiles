package gnupgcmd

import (
	"os"
	"path/filepath"
	"strings"

	secretcmd "gabyx-cli/pkg/cmd/secret"
	gexec "gabyx-cli/pkg/exec"

	"github.com/gabyx/quitsh/pkg/errors"
	"github.com/gabyx/quitsh/pkg/exec"
	"github.com/gabyx/quitsh/pkg/log"
	"github.com/spf13/cobra"
)

const longDescInstall = `
    Imports the PGP keys in the GnuPG home directory '--gnupg-home'
    into its keyring. Home Manager links these files there
    ('components/nix/home/gabyx/config-secrets.nix'):
      - '<name>-private.asc.age': the private key (age-encrypted).
      - '<name>-private.passphrase.age': its passphrase (age-encrypted).
      - '<name>-public.asc': the public key.
    The age files are decrypted with the chezmoi age key, which is retrieved
    like 'gabyx secret get' does (Bitwarden or prompt, cached with a Yubikey).
    Afterwards the known keys get the owner trust level 5.
`

const (
	// Bitwarden item and field with the chezmoi age key.
	chezmoiKeyBwID    = "3cc1b9eb-2504-4cec-8dda-b17501145099"
	chezmoiKeyBwField = "login.password"

	ownerTrustLevel = "5"

	permPrivateFile os.FileMode = 0o600
)

// The fingerprints of the keys which get the owner trust level 5.
//
//nolint:gochecknoglobals // Allowed for constant definitions.
var trustedKeys = []string{
	"90AECCB97AD34CE43AED9402E969172AB0757EB8",
	"F24F52A877FC8A640A836E1DF9E3B0FF9D4E7A81",
	"C2F8DE28F8AB11118966910837A5F59C07097058",
}

type installArgs struct {
	gnupgHome      string
	yubikey        string
	keyCachePrefix string
}

func addInstallCmd(parent *cobra.Command) {
	var args installArgs

	cmd := &cobra.Command{
		Use:   "install",
		Short: "Import the age-encrypted PGP keys in the GnuPG home directory.",
		Long:  longDescInstall,
		Example: "  gabyx gnupg install\n" +
			"  gabyx gnupg install --yubikey s1",
		Args: cobra.NoArgs,
		PreRunE: func(_cmd *cobra.Command, _args []string) error {
			return setInstallDefaults(&args)
		},
		RunE: func(_cmd *cobra.Command, _args []string) error {
			return install(&args)
		},
	}

	cmd.Flags().
		StringVar(&args.gnupgHome, "gnupg-home", os.Getenv("GNUPGHOME"),
			"The GnuPG home directory (default: env. 'GNUPGHOME' or '~/.config/gnupg').")
	cmd.Flags().
		StringVarP(&args.yubikey, "yubikey", "y", os.Getenv("YUBIKEY_NAME"),
			"Yubikey name (default: env. 'YUBIKEY_NAME' or 'normal').")
	cmd.Flags().
		StringVar(&args.keyCachePrefix, "key-cache", "",
			"File prefix of the Yubikey-encrypted chezmoi age key "+
				"(default: '~/.local/state/gabyx/gnupg-install/chezmoi-key').")

	parent.AddCommand(cmd)
}

func setInstallDefaults(args *installArgs) error {
	home, err := os.UserHomeDir()
	if err != nil {
		return err
	}

	if args.gnupgHome == "" {
		args.gnupgHome = filepath.Join(home, ".config", "gnupg")
	}

	if args.yubikey == "" {
		args.yubikey = "normal"
	}

	if args.keyCachePrefix == "" {
		stateDir := os.Getenv("XDG_STATE_HOME")
		if stateDir == "" {
			stateDir = filepath.Join(home, ".local", "state")
		}
		args.keyCachePrefix = filepath.Join(stateDir, "gabyx", "gnupg-install", "chezmoi-key")
	}

	return nil
}

func install(args *installArgs) error {
	privateFiles, err := filepath.Glob(filepath.Join(args.gnupgHome, "*-private.asc.age"))
	if err != nil {
		return err
	} else if len(privateFiles) == 0 {
		return errors.New("no files '*-private.asc.age' in '%s'", args.gnupgHome)
	}

	identity, err := secretcmd.Get(
		chezmoiKeyBwID, chezmoiKeyBwField, args.yubikey,
		"Chezmoi encryption age identity: ", args.keyCachePrefix)
	if err != nil {
		return errors.AddContext(err, "could not get the chezmoi age key")
	}

	// `XDG_RUNTIME_DIR` is a tmpfs only accessible by the user.
	tmpDir, err := os.MkdirTemp(os.Getenv("XDG_RUNTIME_DIR"), "gabyx-gnupg-install-*")
	if err != nil {
		return err
	}
	defer func() { _ = os.RemoveAll(tmpDir) }() //nolint:gosec // Temporary dir in `XDG_RUNTIME_DIR`.

	identityFile := filepath.Join(tmpDir, "identity")
	//nolint:gosec // Temporary dir in `XDG_RUNTIME_DIR`.
	err = os.WriteFile(identityFile, []byte(identity+"\n"), permPrivateFile)
	if err != nil {
		return err
	}

	gpg := exec.NewCmdCtxBuilder().
		BaseCmd(gexec.ExtCmdGpg).
		Env("GNUPGHOME=" + args.gnupgHome).
		EnableCaptureError().
		Build()

	age := exec.NewCmdCtxBuilder().
		BaseCmd(gexec.ExtCmdAge).
		BaseArgs("-d", "-i", identityFile).
		EnableCaptureError().
		Build()

	for _, privateFile := range privateFiles {
		err = installKey(gpg, age, privateFile, tmpDir)
		if err != nil {
			return err
		}
	}

	err = setOwnerTrust(gpg, trustedKeys)
	if err != nil {
		return err
	}

	log.Info("Successfully installed all PGP keys.")

	return nil
}

// installKey imports the private key `privateFile` with its passphrase and
// the public key.
func installKey(gpg *exec.CmdContext, age *exec.CmdContext, privateFile string, tmpDir string) error {
	base := strings.TrimSuffix(privateFile, "-private.asc.age")
	passphraseFile := base + "-private.passphrase.age"
	publicFile := base + "-public.asc"

	log.Info("Install private PGP key.", "path", privateFile, "passphrase", passphraseFile)

	passphrase, err := age.Get(passphraseFile)
	if err != nil {
		return errors.AddContext(err, "could not decrypt '%s'", passphraseFile)
	}

	privateKey, err := age.Get(privateFile)
	if err != nil {
		return errors.AddContext(err, "could not decrypt '%s'", privateFile)
	}

	passFile := filepath.Join(tmpDir, "passphrase")
	//nolint:gosec // Temporary dir in `XDG_RUNTIME_DIR`.
	err = os.WriteFile(passFile, []byte(passphrase+"\n"), permPrivateFile)
	if err != nil {
		return err
	}
	defer func() { _ = os.Remove(passFile) }() //nolint:gosec // Temporary dir in `XDG_RUNTIME_DIR`.

	err = gpg.WithStdin(strings.NewReader(privateKey)).
		Check("--import", "--passphrase-file", passFile, "--pinentry-mode", "loopback", "--armor")
	if err != nil {
		return errors.AddContext(err, "import of PGP file '%s' failed", privateFile)
	}

	log.Info("Install public PGP key.", "path", publicFile)

	err = gpg.Check("--import", "--pinentry-mode", "loopback", "--armor", publicFile)
	if err != nil {
		return errors.AddContext(err, "import of PGP file '%s' failed", publicFile)
	}

	return nil
}

// setOwnerTrust sets the owner trust level 5 for the keys `trusted`
// (lines `<fingerprint>:5:` for `gpg --import-ownertrust`).
func setOwnerTrust(gpg *exec.CmdContext, trusted []string) error {
	var trust strings.Builder
	for _, fpr := range trusted {
		trust.WriteString(fpr + ":" + ownerTrustLevel + ":\n")
	}

	log.Info("Setting trust level for known keys.")

	return gpg.WithStdin(strings.NewReader(trust.String())).Check("--import-ownertrust")
}
