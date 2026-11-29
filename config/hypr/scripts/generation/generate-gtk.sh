#!/usr/bin/env bash
# generate-gtk.sh
# Renders gtk-template.css from theme.json into ~/.config/gtk-3.0/gtk.css
# (Thunar and every other GTK3 app). Token rules: render-template.sh.
set -euo pipefail
exec "$HOME/.config/hypr/scripts/generation/render-template.sh" \
  "$HOME/.config/gtk-3.0/gtk-template.css" \
  "$HOME/.config/gtk-3.0/gtk.css"
