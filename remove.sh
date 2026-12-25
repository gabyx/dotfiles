#!/usr/bin/env bash
# Remove the files in `$HOME` which `chezmoi` deployed from source files
# which were deleted (or moved out of `components/config`) in the
# given Git range (default: the last two commits, `HEAD~2..HEAD`).
#
# Usage:
#   ./remove.sh                 # Dry run: only print what would be removed.
#   ./remove.sh --run           # Remove the files.
#   ./remove.sh --run HEAD~3    # Use the range `HEAD~3..HEAD`.
#
# Targets which are symlinks into `/nix/store` (managed by Home Manager)
# are never removed.

set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SOURCE_DIR="components/config" # Same as in `.chezmoiroot`.

run="false"
if [ "${1:-}" = "--run" ]; then
    run="true"
    shift
fi
base="${1:-HEAD~2}"

# Convert one chezmoi source path component to its target name.
# Prints nothing if the component does not produce a target.
function target_name() {
    local name="$1"
    local encrypted="false"

    case "$name" in
    .chezmoi* | run_* | remove_*) return 0 ;;
    esac

    while true; do
        case "$name" in
        encrypted_*)
            encrypted="true"
            name="${name#encrypted_}"
            ;;
        private_*) name="${name#private_}" ;;
        readonly_*) name="${name#readonly_}" ;;
        executable_*) name="${name#executable_}" ;;
        exact_*) name="${name#exact_}" ;;
        empty_*) name="${name#empty_}" ;;
        create_*) name="${name#create_}" ;;
        modify_*) name="${name#modify_}" ;;
        symlink_*) name="${name#symlink_}" ;;
        external_*) name="${name#external_}" ;;
        literal_*)
            name="${name#literal_}"
            break
            ;;
        *) break ;;
        esac
    done

    case "$name" in
    dot_*) name=".${name#dot_}" ;;
    esac

    name="${name%.tmpl}"
    name="${name%.literal}"
    if [ "$encrypted" = "true" ]; then
        name="${name%.age}"
    fi

    echo "$name"
}

# Convert a chezmoi source path (relative to `SOURCE_DIR`) to the target path.
function target_path() {
    local path="$1"
    local target="$HOME"
    local part name

    IFS='/' read -r -a parts <<<"$path"
    for part in "${parts[@]}"; do
        name=$(target_name "$part")
        [ -n "$name" ] || return 0
        target="$target/$name"
    done

    echo "$target"
}

cd "$ROOT_DIR"

# All source files which do not exist anymore in `HEAD`.
# Renames out of `SOURCE_DIR` show up as deletions with this path filter.
mapfile -t deleted < <(
    git diff --name-only --no-renames --diff-filter=D "$base" HEAD -- "$SOURCE_DIR"
)

echo "Range: '$base..HEAD', deleted source files: ${#deleted[@]}"
[ "$run" = "true" ] || echo "Dry run, use '--run' to remove the files."

declare -A dirs=()
count=0

for src in "${deleted[@]}"; do
    target=$(target_path "${src#"$SOURCE_DIR"/}")
    [ -n "$target" ] || continue

    if [ -L "$target" ] && [[ "$(readlink "$target")" == /nix/store/* ]]; then
        echo "skip (Home Manager): $target"
        continue
    fi

    if [ -e "$target" ] || [ -L "$target" ]; then
        echo "remove: $target"
        count=$((count + 1))
        dirs["$(dirname "$target")"]=1

        if [ "$run" = "true" ]; then
            rm -f "$target"
        fi
    fi
done

# Remove directories which are empty now, up to (excluding) `$HOME`
# and `$HOME/.config`.
if [ "$run" = "true" ]; then
    for dir in "${!dirs[@]}"; do
        while [ "$dir" != "$HOME" ] && [ "$dir" != "$HOME/.config" ] &&
            rmdir "$dir" 2>/dev/null; do
            echo "removed empty dir: $dir"
            dir=$(dirname "$dir")
        done
    done
fi

echo "Files: $count"
