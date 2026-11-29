#!/usr/bin/env bash
# apply-vivaldi-prefs.sh - merge the repo's tracked Vivaldi settings
# (config/vivaldi/Preferences, written by tools/capture-vivaldi.sh) into an
# EXISTING live profile. 05-dotfiles-copy.sh only seeds Preferences when no
# profile exists, so a machine that already had Vivaldi keeps its own tab
# bar, bookmark bar and toolbar layout until you run this.
#
# Merge, not replace: the live Preferences also holds sessions, sign-in,
# sync and extension state, which the repo never carries. For every key in
# the repo file the repo value wins (objects are merged key by key, lists
# and plain values are replaced); everything else in the live file is left
# alone. Two exceptions:
#   - vivaldi.themes.user is merged by theme id, so the rice-managed theme
#     that vivaldi-rice.sh keeps in the live profile survives.
#   - default_search_provider*: Chromium tracks these with a tamper check
#     (protection.macs) and may reset them if changed behind its back, so
#     they're skipped here. Set the search engine in Settings instead.
# The old file is kept as Preferences.bak.<epoch>.
#   Usage: tools/apply-vivaldi-prefs.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../scripts/lib/common.sh"

SRC="$SCRIPT_DIR/../config/vivaldi/Preferences"
PROFILE="$HOME/.config/vivaldi/Default"

[[ -f "$SRC" ]] || { err "No $SRC in the repo. Capture one first with tools/capture-vivaldi.sh."; exit 1; }
[[ -f "$PROFILE/Preferences" ]] \
    || { err "No live profile at $PROFILE. Launch and quit Vivaldi once, or let 05-dotfiles-copy.sh seed it."; exit 1; }
# Vivaldi rewrites Preferences on exit, which would undo the merge.
if pgrep -x vivaldi-bin &>/dev/null; then
    err "Vivaldi is running. Quit it fully (pgrep -x vivaldi-bin prints nothing) and retry."
    exit 1
fi

tmp="$(mktemp "$PROFILE/.Preferences.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

python3 -I - "$SRC" "$PROFILE/Preferences" "$tmp" <<'PY'
import json, sys
src, live_path, out_path = sys.argv[1:]
repo = json.load(open(src))
live = json.load(open(live_path))

for k in ("default_search_provider", "default_search_provider_data"):
    if repo.pop(k, None) is not None:
        print(f"apply-vivaldi-prefs: skipped {k} (tamper-checked; set it in Settings)")

def merge(dst, src, path=""):
    for k, v in src.items():
        here = f"{path}.{k}" if path else k
        if here == "vivaldi.themes.user" and isinstance(dst.get(k), list):
            ids = {t.get("id") for t in v}
            dst[k] = v + [t for t in dst[k] if t.get("id") not in ids]
        elif isinstance(v, dict) and isinstance(dst.get(k), dict):
            merge(dst[k], v, here)
        else:
            dst[k] = v

merge(live, repo)
with open(out_path, "w") as f:
    json.dump(live, f, separators=(",", ":"))
json.load(open(out_path))  # never put a broken file in place
PY

if cmp -s "$tmp" "$PROFILE/Preferences"; then
    log "Live Preferences already match the repo's tracked settings."
    exit 0
fi
cp --preserve=mode "$PROFILE/Preferences" "$PROFILE/Preferences.bak.$(date +%s)"
chmod 600 "$tmp"
mv "$tmp" "$PROFILE/Preferences"
trap - EXIT
log "Merged tracked settings into $PROFILE/Preferences. Start Vivaldi to see them."
