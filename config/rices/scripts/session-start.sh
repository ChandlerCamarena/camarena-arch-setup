#!/usr/bin/env bash
# session-start.sh - run by Hyprland at login (hypr/modules/autostart.lua).
# The rice you pick is stored in files (symlinks, .active, generated
# configs), so it survives reboots by itself. This only re-applies the
# settings kept in dconf, which a switch run without a session bus (fresh
# install from a TTY) could not set.
set -euo pipefail
source "$HOME/.config/rices/scripts/lib.sh"
rice="$(active_rice_dir)"
gsettings set org.gnome.desktop.interface gtk-theme "Rice-$(basename "$rice")" 2>/dev/null || true
if [[ -x "$rice/apply.sh" ]]; then
    "$rice/apply.sh" || true
fi
