package gnupgcmd

import (
	"github.com/spf13/cobra"
)

func AddCmd(root *cobra.Command) {
	gnupgCmd := &cobra.Command{
		Use:   "gnupg",
		Short: "GnuPG commands.",
	}

	addInstallCmd(gnupgCmd)

	root.AddCommand(gnupgCmd)
}
