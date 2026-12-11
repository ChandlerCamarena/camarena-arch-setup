#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"
require_not_root

log "Deploying SDDM theme..."
SDDM_THEME_SRC="$SCRIPT_DIR/../config/sddm/retrowave"
SDDM_THEME_DEST="/usr/share/sddm/themes/retrowave"

if [[ ! -d "$SDDM_THEME_SRC" ]]; then
    err "SDDM theme source not found at $SDDM_THEME_SRC"
    exit 1
fi

sudo mkdir -p "$SDDM_THEME_DEST"
sudo cp -r "$SDDM_THEME_SRC"/* "$SDDM_THEME_DEST/"

# The active rice's look reaches the login screen through a folder you own
# (rices/scripts/sddm-sync.sh writes it on every rice switch, no sudo):
# the root-owned theme only links to it.
SDDM_SHARED=/var/lib/rice-sddm
sudo install -d -m 755 -o "$USER" -g "$(id -gn)" "$SDDM_SHARED"
sudo ln -sfn "$SDDM_SHARED/theme.conf"    "$SDDM_THEME_DEST/theme.conf"
sudo ln -sfn "$SDDM_SHARED/wallpaper.png" "$SDDM_THEME_DEST/wallpaper.png"
# Left by the old copy-based deploy; the theme reads theme.conf now
sudo rm -f "$SDDM_THEME_DEST/theme.json"
bash "$HOME/.config/rices/scripts/sddm-sync.sh"

sudo mkdir -p /etc/sddm.conf.d
printf '[Theme]\nCurrent=retrowave\n' | sudo tee /etc/sddm.conf.d/theme.conf > /dev/null
log "SDDM theme deployed and set as current."

SERVICES=(
    sddm
    NetworkManager
    bluetooth
)
for svc in "${SERVICES[@]}"; do
    if systemctl is-enabled --quiet "$svc" 2>/dev/null; then
        log "$svc already enabled."
    else
        log "Enabling $svc..."
        sudo systemctl enable "$svc"
    fi
done

# /home snapper config + timeline/cleanup timers. Root config and hooks
# were set up in 01's snapper bootstrap; see lib/snapshots.sh.
source "$SCRIPT_DIR/lib/snapshots.sh"
if command_exists snapper; then
    snapshots_create_config home /home
    snapshots_apply_settings home
    snapshots_exclude_dirs
    snapshots_enable_timers
fi

# One ssh-agent per session (config/systemd/user/ssh-agent.service). gcr's
# agent, pulled in by GTK/keyring deps, is socket-activated by default and
# sets SSH_AUTH_SOCK after environment.d does, which would silently win.
log "Enabling ssh-agent.service (user)..."
systemctl --user daemon-reload
systemctl --user enable --now ssh-agent.service
if systemctl --user cat gcr-ssh-agent.socket &>/dev/null; then
    log "Masking gcr-ssh-agent (it would override SSH_AUTH_SOCK)..."
    systemctl --user mask gcr-ssh-agent.socket gcr-ssh-agent.service
fi

if command_exists openrgb; then
    log "Loading i2c modules for OpenRGB (DRAM/SMBus devices)..."
    sudo install -Dm644 "$SCRIPT_DIR/../config/modules-load/i2c-rgb.conf" /etc/modules-load.d/i2c-rgb.conf
    sudo modprobe -a i2c-dev i2c-i801 || err "i2c modprobe failed; DRAM RGB will appear after reboot."
    log "Enabling openrgb.service (user) and applying the active rgb profile..."
    systemctl --user daemon-reload
    systemctl --user enable openrgb.service
fi
log "Service stage complete. Services will start on next boot."
