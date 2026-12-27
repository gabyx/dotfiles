package secretcmd

import (
	iofs "io/fs"
	"os"
	"path/filepath"
	"strings"

	"gabyx-cli/pkg/process"

	"github.com/gabyx/quitsh/pkg/errors"
	fs "github.com/gabyx/quitsh/pkg/filesystem"
	"github.com/gabyx/quitsh/pkg/log"
	"github.com/spf13/cobra"
)

const longDescApplyEvolution = `
    Copies the Evolution and GNOME Online Accounts files, which the NixOS
    agenix module decrypted to '<agenix-dir>/{evolution,goa-1.0}', to
    '~/.config/{evolution,goa-1.0}' and overwrites existing files.
    Each copy gets the permission bits of its source file, the directories
    'evolution/{mail,signatures,sources}' get the mode 0700.
    Nothing is decrypted. Home Manager does not link these files, because
    Evolution and goa-daemon rewrite them.
`

const (
	permPrivateDir os.FileMode = 0o700
	permDir        os.FileMode = 0o755
	permFile       os.FileMode = 0o644
)

// The directories in the agenix directory which are copied.
//
//nolint:gochecknoglobals // Allowed for constant definitions.
var evolutionDirs = []string{"evolution", "goa-1.0"}

// The target directories (relative to '~/.config') with mode 0700
// (chezmoi 'private_' directories before).
//
//nolint:gochecknoglobals // Allowed for constant definitions.
var evolutionPrivateDirs = []string{
	"evolution/mail",
	"evolution/signatures",
	"evolution/sources",
}

// The processes which must not run during the copy.
//
//nolint:gochecknoglobals // Allowed for constant definitions.
var evolutionProcesses = []string{"evolution", "evolution-source-registry"}

type applyEvolutionArgs struct {
	agenixDir string
	dryRun    bool
	force     bool
}

func addApplyEvolutionCmd(parent *cobra.Command) {
	var args applyEvolutionArgs

	cmd := &cobra.Command{
		Use:   "apply-evolution",
		Short: "Copy the agenix-decrypted Evolution and GNOME Online Accounts files to '~/.config'.",
		Long:  longDescApplyEvolution,
		Example: "  gabyx secret apply-evolution --dry-run\n" +
			"  gabyx secret apply-evolution --force",
		Args: cobra.NoArgs,
		RunE: func(_cmd *cobra.Command, _args []string) error {
			return applyEvolution(&args)
		},
	}

	cmd.Flags().
		StringVar(&args.agenixDir, "agenix-dir", "/run/agenix",
			"The directory with the decrypted secrets (NixOS 'age.secretsDir').")
	cmd.Flags().
		BoolVar(&args.dryRun, "dry-run", false, "Print source, target and mode, write nothing.")
	cmd.Flags().
		BoolVar(&args.force, "force", false, "Do not stop if Evolution is running.")

	parent.AddCommand(cmd)
}

func applyEvolution(args *applyEvolutionArgs) error {
	if !args.force {
		running, err := process.Running(evolutionProcesses, os.Geteuid())
		if err != nil {
			return errors.AddContext(err, "could not list processes")
		}

		if len(running) != 0 {
			return errors.New(
				"processes '%v' are running, stop them with "+
					"'evolution --force-shutdown' and "+
					"'systemctl --user stop evolution-source-registry.service' "+
					"or use '--force'", strings.Join(running, ", "))
		}
	}

	home, err := os.UserHomeDir()
	if err != nil {
		return err
	}

	err = copyAgenixFiles(args.agenixDir, filepath.Join(home, ".config"), args.dryRun)
	if err != nil {
		return err
	}

	log.Info("goa-daemon reads 'accounts.conf' only at start: " +
		"log out or run 'systemctl --user restart dbus-broker'.")

	return nil
}

// copyAgenixFiles copies all regular files in `<agenixDir>/{evolution,goa-1.0}`
// to `<configDir>/<path relative to agenixDir>` and sets the mode 0700
// on the directories `evolutionPrivateDirs`.
func copyAgenixFiles(agenixDir string, configDir string, dryRun bool) error {
	for _, dir := range evolutionDirs {
		srcDir := filepath.Join(agenixDir, dir)

		info, err := os.Stat(srcDir)
		if err != nil || !info.IsDir() {
			return errors.New(
				"source directory '%s' does not exist: agenix activation did not run "+
					"or 'settings.secrets.enable = false'", srcDir)
		}

		err = filepath.WalkDir(srcDir, func(src string, d iofs.DirEntry, e error) error {
			if e != nil {
				return e
			}

			if !d.Type().IsRegular() {
				return nil
			}

			rel, e := filepath.Rel(agenixDir, src)
			if e != nil {
				return e
			}

			return copyAgenixFile(src, filepath.Join(configDir, rel), dryRun)
		})
		if err != nil {
			return errors.AddContext(err, "could not copy files in '%s'", srcDir)
		}
	}

	if dryRun {
		return nil
	}

	return setPrivateDirModes(configDir)
}

// setPrivateDirModes sets the mode 0700 on the existing directories
// `evolutionPrivateDirs` in `configDir`.
func setPrivateDirModes(configDir string) error {
	for _, dir := range evolutionPrivateDirs {
		p := filepath.Join(configDir, dir)
		if !fs.Exists(p) {
			continue
		}

		err := os.Chmod(p, permPrivateDir)
		if err != nil {
			return errors.AddContext(err, "could not set the mode of '%s'", p)
		}
	}

	return nil
}

// copyAgenixFile copies `src` to `target` and sets the permission bits of `src`.
func copyAgenixFile(src string, target string, dryRun bool) error {
	info, err := os.Stat(src)
	if err != nil {
		return err
	}
	mode := info.Mode().Perm()

	if dryRun {
		log.Info("Dry-run: copy.", "source", src, "target", target, "mode", mode.String())

		return nil
	}

	err = os.MkdirAll(filepath.Dir(target), permDir)
	if err != nil {
		return err
	}

	content, err := os.ReadFile(src)
	if err != nil {
		return errors.AddContext(err, "could not read '%s'", src)
	}

	err = os.WriteFile(target, content, permFile) //nolint:gosec // Target below '~/.config'.
	if err == nil {
		// `WriteFile` does not change the mode of an existing file.
		err = os.Chmod(target, mode)
	}

	if err != nil {
		return errors.AddContext(err, "could not write '%s'", target)
	}

	log.Info("Copied.", "target", target, "mode", mode.String())

	return nil
}
