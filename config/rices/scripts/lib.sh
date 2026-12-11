#!/usr/bin/env bash
# lib.sh - helpers shared by switch.sh and the theme generators.
# Sourced, not run. See ../README.md for the rice folder layout.

# shellcheck disable=SC2034  # used by the scripts that source this
RICES="$HOME/.config/rices"

# Directory of the active rice: hypr/theme.json is a symlink into it.
active_rice_dir() {
    dirname "$(readlink -f "$HOME/.config/hypr/theme.json")"
}

# rice_template <name> <shared default>
# Prints the active rice's templates/<name> if it ships one, else the
# shared default, so a rice can restyle an app without touching others.
rice_template() {
    local own
    own="$(active_rice_dir)/templates/$1"
    if [[ -f "$own" ]]; then printf '%s\n' "$own"; else printf '%s\n' "$2"; fi
}
