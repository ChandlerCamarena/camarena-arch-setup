#!/usr/bin/env bash
# render-template.sh <template> <output>
# Generic theme.json token renderer, shared by generate-gtk.sh and
# vivaldi-rice.sh. Replaces {{key}} tokens in <template> with values from
# ~/.config/hypr/theme.json and writes <output>.
# Key flattening: nested keys are joined with "_", and a leading "colors_"
# prefix is dropped (colors.coral -> {{coral}}, font.family -> {{font_family}}).
# Fails, without touching <output>, if any token is left unresolved: a rice
# missing a key would otherwise ship a half-broken config silently.
set -euo pipefail

THEME_JSON="$HOME/.config/hypr/theme.json"
TEMPLATE="${1:?usage: render-template.sh <template> <output>}"
OUTPUT="${2:?usage: render-template.sh <template> <output>}"
NAME="render-template.sh"

[[ -f "$THEME_JSON" ]] || { echo "$NAME: $THEME_JSON not found" >&2; exit 1; }
[[ -f "$TEMPLATE"   ]] || { echo "$NAME: $TEMPLATE not found" >&2; exit 1; }

mapfile -t pairs < <(jq -r '
  paths(scalars) as $p | "\($p | map(tostring) | join(".")) = \(getpath($p))"
' "$THEME_JSON")

mkdir -p "$(dirname "$OUTPUT")"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
cp "$TEMPLATE" "$tmp"

for line in "${pairs[@]}"; do
  key="${line%% = *}"
  val="${line#* = }"
  flat_key="${key//./_}"
  flat_key="${flat_key#colors_}"
  # Escape sed replacement metacharacters (& | \) in the value.
  val_esc="$(printf '%s' "$val" | sed -e 's/[&|\\]/\\&/g')"
  sed -i "s|{{${flat_key}}}|${val_esc}|g" "$tmp"
done

if leftover="$(grep -o '{{[A-Za-z0-9_]*}}' "$tmp" | sort -u)" && [[ -n "$leftover" ]]; then
  echo "$NAME: theme.json has no value for these tokens in $TEMPLATE:" >&2
  echo "$leftover" | sed 's/^/  /' >&2
  exit 1
fi

mv "$tmp" "$OUTPUT"
trap - EXIT
echo "$NAME: wrote $OUTPUT"
