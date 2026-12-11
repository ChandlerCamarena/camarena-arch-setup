#!/usr/bin/env bash
# sddm-sync.sh - give the login screen (SDDM) the active rice's look.
#
# The SDDM theme in /usr/share/sddm/themes/retrowave is root-owned, so its
# theme.conf and wallpaper.png are symlinks into $SHARED, a folder owned by
# you that scripts/06-services.sh creates once. Rice switches then update
# the login screen without sudo. The greeter runs as the sddm user, so
# everything written here must stay world-readable.
set -euo pipefail

SHARED=/var/lib/rice-sddm
THEME="$HOME/.config/hypr/theme.json"
WALLPAPER="$HOME/.config/hypr/wallpapers/wallpaper.png"

if [[ ! -d "$SHARED" || ! -w "$SHARED" ]]; then
    echo "[sddm-sync] $SHARED missing or not writable: run scripts/06-services.sh once (update.sh does)" >&2
    exit 0
fi

# INI reads "#" as a comment, so colors go in as bare hex. Role mapping
# matches what the theme's Main.qml calls each color.
tmp="$(mktemp "$SHARED/.theme.conf.XXXXXX")"
jq -r '
  "# Written by rices/scripts/sddm-sync.sh from the active rice. Do not edit.",
  "[General]",
  "bg=\(.colors.bg_dark)",
  "surface=\(.colors.bg)",
  "accent=\(.colors.coral)",
  "accent2=\(.colors.purple)",
  "fg=\(.colors.fg)",
  "fg_dim=\(.colors.fg_dim)",
  "success=\(.colors.cyan)",
  "failure=\(.colors.error)",
  "field=\(.colors.bg_float)",
  "border=\(.colors.border_inactive[0:6])",
  "warning=\(.colors.warning)",
  "font=\(.font.family)",
  "backdrop=\(if .mode == "light" then 0.8 else 0 end)"
' "$THEME" > "$tmp"
chmod 644 "$tmp"
mv -f "$tmp" "$SHARED/theme.conf"

tmp="$(mktemp "$SHARED/.wallpaper.png.XXXXXX")"
cp "$WALLPAPER" "$tmp"
chmod 644 "$tmp"
mv -f "$tmp" "$SHARED/wallpaper.png"

echo "[sddm-sync] login screen now uses $(basename "$(dirname "$(readlink -f "$THEME")")")"
