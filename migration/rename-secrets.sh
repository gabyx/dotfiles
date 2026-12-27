#!/usr/bin/env bash
# Rename the chezmoi source paths to plain relative paths (`migration/plan.md`).
#
# Usage:
#   migration/rename-secrets.sh secrets [--run]
#       Moves all files in `components/secrets/config/{dot_config,private_dot_ssh}`
#       to `components/secrets/config/<new-rel>` with `git mv`.
#   migration/rename-secrets.sh links [--run]
#       Moves all symlinks in `components/config/dot_config/**` and
#       `components/config/private_dot_ssh/*.age` to
#       `components/nix/home/gabyx/config/<new-rel>` with `git mv`.
#
# Without `--run`, the script only prints the old -> new list (dry run).

set -euo pipefail

ROOT_DIR=$(git rev-parse --show-toplevel)
mode="${1:-}"
run="${2:-}"

# Map one chezmoi source path (relative to the chezmoi root) to the new path.
# Per path component, remove `encrypted_`, `private_`, `readonly_`, `executable_`
# (in this order). `dot_config/` is removed as a level,
# `private_dot_ssh` -> `ssh`, `private_dot_gnupg` -> `gnupg`.
function map_path() {
    local path="$1"
    local out=()
    local comp

    IFS="/" read -r -a comps <<<"$path"
    for i in "${!comps[@]}"; do
        comp="${comps[$i]}"

        if [ "$i" -eq 0 ]; then
            case "$comp" in
            dot_config) continue ;;
            private_dot_ssh)
                out+=("ssh")
                continue
                ;;
            private_dot_gnupg)
                out+=("gnupg")
                continue
                ;;
            esac
        fi

        comp="${comp#encrypted_}"
        comp="${comp#private_}"
        comp="${comp#readonly_}"
        comp="${comp#executable_}"
        out+=("$comp")
    done

    (
        IFS="/"
        echo "${out[*]}"
    )
}

function check_collisions() {
    local dups
    dups=$(printf "%s\n" "$@" | sort | uniq -d)
    if [ -n "$dups" ]; then
        echo "Name collisions:" >&2
        echo "$dups" >&2
        exit 1
    fi
}

case "$mode" in
secrets)
    repo="$ROOT_DIR/components/secrets"
    base="config"
    readarray -t old < <(git -C "$repo" ls-files "$base/dot_config" "$base/private_dot_ssh")
    dest_base="$repo/config"
    ;;
links)
    repo="$ROOT_DIR"
    base="components/config"
    readarray -t old < <(
        git -C "$repo" ls-files -s "$base/dot_config" "$base/private_dot_ssh" |
            awk '$1 == "120000" { print $4 }'
    )
    dest_base="$repo/components/nix/home/gabyx/config"
    ;;
*)
    echo "Usage: $0 secrets|links [--run]" >&2
    exit 1
    ;;
esac

new=()
for f in "${old[@]}"; do
    new+=("$(map_path "${f#"$base"/}")")
done

check_collisions "${new[@]}"

for i in "${!old[@]}"; do
    dest="$dest_base/${new[$i]}"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        echo "Destination exists: '$dest'" >&2
        exit 1
    fi
    echo "${old[$i]} -> ${dest#"$ROOT_DIR"/}"
done

echo "Count: ${#old[@]}"

if [ "$run" != "--run" ]; then
    echo "Dry run. Use '--run' to move the files."
    exit 0
fi

for i in "${!old[@]}"; do
    dest="$dest_base/${new[$i]}"
    mkdir -p "$(dirname "$dest")"
    git -C "$repo" mv "${old[$i]}" "$dest"
done

echo "Moved ${#old[@]} files."
