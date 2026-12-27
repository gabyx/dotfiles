package secretcmd

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// writeFile writes `content` to `<root>/<rel>` with mode `mode`.
func writeFile(t *testing.T, root string, rel string, content string, mode os.FileMode) {
	t.Helper()

	p := filepath.Join(root, rel)
	require.NoError(t, os.MkdirAll(filepath.Dir(p), 0o755))
	require.NoError(t, os.WriteFile(p, []byte(content), mode))
	require.NoError(t, os.Chmod(p, mode)) // `WriteFile` applies the umask.
}

func TestCopyAgenixFiles(t *testing.T) {
	t.Parallel()

	agenixDir := filepath.Join(t.TempDir(), "agenix")
	configDir := filepath.Join(t.TempDir(), "config")

	files := map[string]os.FileMode{
		"evolution/mail/filters.xml":        0o600,
		"evolution/signatures/b3233357":     0o644,
		"evolution/sources/041ebe1b.source": 0o600,
		"evolution/sources/0663a976.source": 0o600,
		"goa-1.0/accounts.conf":             0o644,
	}
	for rel, mode := range files {
		writeFile(t, agenixDir, rel, "content of "+rel, mode)
	}

	// Not copied: not in `evolutionDirs`.
	writeFile(t, agenixDir, "ssh/config", "ssh", 0o600)

	// Existing target file with another content and mode.
	writeFile(t, configDir, "evolution/sources/041ebe1b.source", "old", 0o644)

	require.NoError(t, copyAgenixFiles(agenixDir, configDir, false))

	for rel, mode := range files {
		p := filepath.Join(configDir, rel)

		content, err := os.ReadFile(p)
		require.NoError(t, err, rel)
		assert.Equal(t, "content of "+rel, string(content), rel)

		info, err := os.Stat(p)
		require.NoError(t, err, rel)
		assert.Equal(t, mode, info.Mode().Perm(), rel)
	}

	for _, rel := range evolutionPrivateDirs {
		info, err := os.Stat(filepath.Join(configDir, rel))
		require.NoError(t, err, rel)
		assert.Equal(t, os.FileMode(0o700), info.Mode().Perm(), rel)
	}

	assert.NoFileExists(t, filepath.Join(configDir, "ssh/config"))

	// No temporary files are left.
	entries, err := os.ReadDir(filepath.Join(configDir, "evolution/sources"))
	require.NoError(t, err)
	assert.Len(t, entries, 2)
}

func TestCopyAgenixFilesDryRun(t *testing.T) {
	t.Parallel()

	agenixDir := filepath.Join(t.TempDir(), "agenix")
	configDir := filepath.Join(t.TempDir(), "config")

	writeFile(t, agenixDir, "evolution/sources/041ebe1b.source", "new", 0o600)
	writeFile(t, agenixDir, "goa-1.0/accounts.conf", "new", 0o644)

	require.NoError(t, copyAgenixFiles(agenixDir, configDir, true))
	assert.NoDirExists(t, configDir)
}

func TestCopyAgenixFilesMissingSource(t *testing.T) {
	t.Parallel()

	agenixDir := filepath.Join(t.TempDir(), "agenix")
	configDir := filepath.Join(t.TempDir(), "config")

	writeFile(t, agenixDir, "evolution/sources/041ebe1b.source", "new", 0o600)

	err := copyAgenixFiles(agenixDir, configDir, false)
	require.Error(t, err)
	assert.Contains(t, err.Error(), "goa-1.0")
}
