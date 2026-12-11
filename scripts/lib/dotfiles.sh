#!/usr/bin/env bash
# shellcheck disable=SC2034  # arrays are consumed by the scripts sourcing this
# dotfiles.sh - the one list of what the dotfiles stage deploys, and where.
# Sourced by scripts/05-dotfiles-copy.sh (deploys it), tools/drift-check.sh
# (compares live against it in both directions) and verify-repo.sh (checks
# every source exists). Add a dotfile here and all three pick it up.
#
# Entries are "<path under config/>|<live path>".

# Whole directories, mirrored file by file: a new file under the repo dir
# deploys without an edit here, one removed from the repo is pruned.
DOTFILE_DIRS=(
    "quickshell|$HOME/.config/quickshell"
    "hypr|$HOME/.config/hypr"
    "kitty|$HOME/.config/kitty"
    "nvim|$HOME/.config/nvim"
    "rofi|$HOME/.config/rofi"
    "Thunar|$HOME/.config/Thunar"
    "gtk-3.0|$HOME/.config/gtk-3.0"
    # gtk-4.0 and gtk-3.0/settings.ini are per rice: rices/<name>/config/
    "git|$HOME/.config/git"
    "zsh|$HOME/.config/zsh"
    "rices|$HOME/.config/rices"
    "environment.d|$HOME/.config/environment.d"
    "ssh/config.d|$HOME/.ssh/config.d"
    "wireplumber|$HOME/.config/wireplumber"
    "xdg-desktop-portal|$HOME/.config/xdg-desktop-portal"
)

# Single files.
DOTFILE_FILES=(
    "mimeapps.list|$HOME/.config/mimeapps.list"
    "vivaldi-stable.conf|$HOME/.config/vivaldi-stable.conf"
    # File, not directory: ~/.config/vivaldi-mods also holds generated
    # rice.css/darkreader.json and your private darkreader-base.json.
    "vivaldi-mods/rice.css.tpl|$HOME/.config/vivaldi-mods/rice.css.tpl"
    "systemd/user/ssh-agent.service|$HOME/.config/systemd/user/ssh-agent.service"
)

# RGB config only where OpenRGB is installed (the rgb profile).
# CAS_ALL_DOTFILES=1 lists it regardless (verify-repo.sh, CI).
if [[ -n ${CAS_ALL_DOTFILES:-} ]] || command -v openrgb &>/dev/null; then
    DOTFILE_DIRS+=("rgb/profiles|$HOME/.config/rgb/profiles")
    DOTFILE_FILES+=(
        "rgb/rgb.py|$HOME/.config/rgb/rgb.py"
        "rgb/rgb|$HOME/.local/bin/rgb"
        "systemd/user/openrgb.service|$HOME/.config/systemd/user/openrgb.service"
    )
fi

# Live directories drift-check scans for files the repo doesn't ship
# (LIVE-ONLY), beyond every DOTFILE_DIRS entry: parents of DOTFILE_FILES
# that you'd plausibly drop a new config into.
DRIFT_SCAN_DIRS=(
    "systemd/user|$HOME/.config/systemd/user"
)
{ [[ -n ${CAS_ALL_DOTFILES:-} ]] || command -v openrgb &>/dev/null; } && DRIFT_SCAN_DIRS+=("rgb|$HOME/.config/rgb")

# Runtime state inside scanned directories: never reported as LIVE-ONLY.
# Bash glob patterns matched against the full live path. *.bak.* (moved
# aside by the dotfiles stage) and symlinks (the active rice, systemd
# .wants links) are always skipped.
DRIFT_RUNTIME=(
    "$HOME/.config/zsh/ohmyzsh/*"
    "$HOME/.config/zsh/.zsh_history"
    "$HOME/.config/zsh/.zcompdump*"
    "$HOME/.config/rices/.active"
    "$HOME/.config/rices/.links"
    "$HOME/.config/gtk-3.0/bookmarks"
    "$HOME/.config/rgb/venv/*"
    "$HOME/.config/rgb/active"
    # Owned by the job-pipeline project, not this repo
    "$HOME/.config/systemd/user/llama-server.service"
    "$HOME/.config/systemd/user/job-pipeline-*"
    "*/__pycache__/*"
)

# "<src>|<dest>" -> src / dest
dotfile_src()  { printf '%s' "${1%%|*}"; }
dotfile_dest() { printf '%s' "${1#*|}"; }
