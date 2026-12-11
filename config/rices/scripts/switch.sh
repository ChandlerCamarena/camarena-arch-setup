#!/usr/bin/env bash
# switch.sh - make ~/.config/rices/<name> the active rice.
#
#   switch.sh <name>               switch and reload the running session
#   switch.sh --no-reload <name>   relink + regenerate only (install/update)
#
# Every consumer reads ~/.config/hypr/theme.json and
# ~/.config/hypr/wallpapers/wallpaper.png, so switching is: repoint
# those two symlinks, swap the rice's own config files (its config/
# folder, symlinked into ~/.config), rerun the generators, run the
# rice's optional apply.sh, then poke whatever's already running.
# Rice folder layout: ../README.md
set -euo pipefail

source "$HOME/.config/rices/scripts/lib.sh"
LINKS="$RICES/.links"   # files the active rice's config/ linked in
HYPR="$HOME/.config/hypr"
GEN="$HYPR/scripts/generation"

log() { echo "[switch] $*"; }
die() { echo "[switch] ERROR: $*" >&2; exit 1; }

reload=1
if [[ "${1:-}" == "--no-reload" ]]; then
    reload=0
    shift
fi
name="${1:-}"

if [[ -z "$name" ]]; then
    echo "Usage: $0 [--no-reload] <rice>" >&2
    rices=()
    for d in "$RICES"/*/theme.json; do
        [[ -f "$d" ]] && rices+=("$(basename "$(dirname "$d")")")
    done
    echo "Rices: ${rices[*]:-none}" >&2
    exit 1
fi

rice="$RICES/$name"
[[ -f "$rice/theme.json" ]]    || die "$rice/theme.json not found"
[[ -f "$rice/wallpaper.png" ]] || die "$rice/wallpaper.png not found"
jq empty "$rice/theme.json"    || die "$rice/theme.json is not valid JSON"

# Remove the links the previous rice made. Only symlinks that still
# point into ~/.config/rices are touched, so a file you put there
# yourself since is never deleted.
unlink_rice_config() {
    [[ -f "$LINKS" ]] || return 0
    local dest
    while IFS= read -r dest; do
        [[ -L "$dest" && "$(readlink "$dest")" == "$RICES/"* ]] && rm -- "$dest"
    done < "$LINKS"
    : > "$LINKS"
}

# Link every file under <rice>/config/ to the same path under ~/.config.
# A regular file already there is replaced if identical, otherwise moved
# aside to <file>.bak.<epoch> so nothing is lost.
link_rice_config() {
    local src="$1/config" f rel dest
    [[ -d "$src" ]] || return 0
    while IFS= read -r -d '' f; do
        rel="${f#"$src"/}"
        dest="$HOME/.config/$rel"
        mkdir -p "$(dirname "$dest")"
        if [[ -e "$dest" && ! -L "$dest" ]]; then
            if cmp -s "$f" "$dest"; then
                rm -- "$dest"
            else
                mv -- "$dest" "$dest.bak.$(date +%s)"
                log "Moved aside $dest (differed from $name's copy)"
            fi
        fi
        ln -sfn "$f" "$dest"
        printf '%s\n' "$dest" >> "$LINKS"
    done < <(find "$src" -type f -print0)
}

unlink_rice_config
link_rice_config "$rice"

mkdir -p "$HYPR/wallpapers"
ln -sfn "$rice/theme.json"    "$HYPR/theme.json"
ln -sfn "$rice/wallpaper.png" "$HYPR/wallpapers/wallpaper.png"
echo "$name" > "$RICES/.active"
log "Active rice: $name"

for g in yazi kitty nvim gtk rofi; do
    bash "$GEN/generate-$g.sh"
done

# Open GTK apps restyle when the gsettings theme name changes, so point it
# at the theme generate-gtk.sh just built. Re-picking the active rice bounces
# through Adwaita, or apps would never notice the regenerated files.
if command -v gsettings &>/dev/null; then
    gtk_theme="Rice-$name"
    if [[ "$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null)" == "'$gtk_theme'" ]]; then
        gsettings set org.gnome.desktop.interface gtk-theme Adwaita 2>/dev/null || true
    fi
    gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme" 2>/dev/null || true
fi

# Vivaldi: UI mod CSS, Dark Reader file and launcher always; the theme
# goes into the profile only while Vivaldi is closed (it rewrites
# Preferences on exit), otherwise on its next launch. Non-fatal: a broken
# Vivaldi shouldn't block the rest of the switch.
bash "$HYPR/scripts/vivaldi/vivaldi-rice.sh" render || log "WARNING: Vivaldi render failed, see above"

# Login screen: no sudo needed, see sddm-sync.sh. Harmless before
# 06-services.sh has created its folder (fresh install).
bash "$RICES/scripts/sddm-sync.sh" || log "WARNING: login screen not updated, see above"

if [[ -x "$rice/apply.sh" ]]; then
    log "Running $name/apply.sh..."
    "$rice/apply.sh"
fi

(( reload )) || exit 0

if hyprctl version &>/dev/null; then
    bash "$GEN/generate-hyprlock.sh" >/tmp/generate-hyprlock.log 2>&1 || true
    hyprctl reload >/dev/null
    # Same path, new symlink target: hyprpaper won't notice without a restart.
    # setsid so it outlives this script (and Quickshell, if it launched us).
    pkill -x hyprpaper || true
    setsid -f hyprpaper >/dev/null 2>&1
fi

# Quickshell's file watcher is pinned to the old symlink target.
qs ipc call theme reload >/dev/null 2>&1 || true

# SIGUSR1 makes kitty reload kitty.conf, which includes colors-generated.conf.
pkill -USR1 -x kitty || true

if command -v rgb &>/dev/null; then
    rgb apply >/dev/null 2>&1 || true
fi


log "Done."
