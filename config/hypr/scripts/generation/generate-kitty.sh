#!/usr/bin/env bash
set -euo pipefail
THEME="$HOME/.config/hypr/theme.json"
OUT="$HOME/.config/kitty/colors-generated.conf"

c() { jq -r ".colors.$1" "$THEME"; }

# A rice with an "ansi" block (light rices need a real 16-color table,
# the palette-derived mapping below assumes a dark background) gets it
# written out verbatim.
if jq -e '.ansi' "$THEME" >/dev/null; then
  jq -r '.ansi | to_entries[] | "\(.key | . + (" " * (22 - length))) #\(.value)"' "$THEME" > "$OUT"
  opacity=$(jq -r '.terminal_opacity // empty' "$THEME")
  [[ -n "$opacity" ]] && echo "background_opacity     $opacity" >> "$OUT"
  echo "font_family            $(jq -r '.font.family' "$THEME")" >> "$OUT"
  exit 0
fi

cat > "$OUT" << INNEREOF
background            #$(c bg)
foreground             #$(c fg)
cursor                 #$(c coral)
selection_background   #$(c coral)
selection_foreground   #$(c bg_dark)
color0                 #$(c bg_dark)
color8                 #$(c purple)
color1                 #$(c error)
color9                 #$(c error)
color2                 #$(c cyan)
color10                #$(c cyan)
color3                 #$(c warning)
color11                #$(c warning)
color5                 #$(c purple)
color13                #$(c purple)
color6                 #$(c cyan)
color14                #$(c cyan)
color7                 #$(c fg)
INNEREOF

# The rice's font, overriding kitty.conf's (this file is included after it).
echo "font_family            $(jq -r '.font.family' "$THEME")" >> "$OUT"
