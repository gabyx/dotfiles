package secretcmd

import (
	iofs "io/fs"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"gabyx-cli/pkg/process"

	"github.com/gabyx/quitsh/pkg/errors"
	"github.com/gabyx/quitsh/pkg/log"
	"github.com/spf13/cobra"
)

const longDescApplyEvolution = `
    Copies the Evolution and GNOME Online Accounts files, which the NixOS
    agenix module decrypted to '<agenix-dir>/{evolution,goa-1.0}', to
    '~/.config/{evolution,goa-1.0}' and overwrites existing files.
    Each copy gets the permission bits of its source file.
    Nothing is decrypted. Home Manager does not link these files, because
    Evolution and goa-daemon rewrite them.
`

const (
	permPrivateDir os.FileMode = 0o700
	permDir        os.FileMode = 0o755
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
// to `<configDir>/<path relative to agenixDir>`.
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

			return copyAgenixFile(src, configDir, rel, dryRun)
		})
		if err != nil {
			return errors.AddContext(err, "could not copy files in '%s'", srcDir)
		}
	}

	return nil
}

// copyAgenixFile copies `src` to `<configDir>/<rel>` over a temporary file
// in the target directory and sets the permission bits of `src`.
func copyAgenixFile(src string, configDir string, rel string, dryRun bool) error {
	target := filepath.Join(configDir, rel)

	info, err := os.Stat(src)
	if err != nil {
		return err
	}
	mode := info.Mode().Perm()

	if dryRun {
		log.Info("Dry-run: copy.", "source", src, "target", target, "mode", mode.String())

		return nil
	}

	err = ensureTargetDir(configDir, filepath.Dir(rel))
	if err != nil {
		return err
	}

	content, err := os.ReadFile(src)
	if err != nil {
		return errors.AddContext(err, "could not read '%s'", src)
	}

	tmp, err := os.CreateTemp(filepath.Dir(target), "."+filepath.Base(target)+".*")
	if err != nil {
		return err
	}
	defer func() { _ = os.Remove(tmp.Name()) }()

	_, err = tmp.Write(content)
	err = errors.Combine(err, tmp.Chmod(mode), tmp.Close())
	if err != nil {
		return errors.AddContext(err, "could not write '%s'", tmp.Name())
	}

	err = os.Rename(tmp.Name(), target)
	if err != nil {
		return errors.AddContext(err, "could not move '%s' to '%s'", tmp.Name(), target)
	}

	log.Info("Copied.", "target", target, "mode", mode.String())

	return nil
}

// ensureTargetDir creates `<configDir>/<rel>` and all its parents below
// `configDir`. The directories in `evolutionPrivateDirs` get mode 0700,
// other new directories mode 0755.
func ensureTargetDir(configDir string, rel string) error {
	var dirs []string
	for d := rel; d != "." && d != string(filepath.Separator); d = filepath.Dir(d) {
		dirs = append(dirs, d)
	}
	slices.Reverse(dirs)

	for _, d := range dirs {
		p := filepath.Join(configDir, d)

		if !slices.Contains(evolutionPrivateDirs, filepath.ToSlash(d)) {
			err := os.MkdirAll(p, permDir)
			if err != nil {
				return err
			}

			continue
		}

		err := os.MkdirAll(p, permPrivateDir)
		if err == nil {
			// `MkdirAll` applies the umask and does not change an existing directory.
			err = os.Chmod(p, permPrivateDir)
		}

		if err != nil {
			return errors.AddContext(err, "could not create directory '%s'", p)
		}
	}

	return nil
}
