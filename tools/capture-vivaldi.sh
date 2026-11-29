#!/usr/bin/env bash
# capture-vivaldi.sh - manual tool, NOT run by install.sh.
# Run this by hand whenever you want the repo's tracked Vivaldi config
# to reflect your current live browser tuning. Overwrites
# config/vivaldi/{Preferences,Bookmarks} in the repo working tree --
# review the diff and commit deliberately, don't blind-commit.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../scripts/lib/common.sh"

VIVALDI_PROFILE="$HOME/.config/vivaldi/Default"
DEST="$SCRIPT_DIR/../config/vivaldi"

if [[ ! -f "$VIVALDI_PROFILE/Preferences" ]]; then
    err "No live Vivaldi Preferences found at $VIVALDI_PROFILE/Preferences"
    exit 1
fi

mkdir -p "$DEST"

# Allowlist, not denylist: Preferences is mostly browser state (sessions,
# pinned tabs, sign-in and sync data, the last save-file directory, site
# blocklists, device GUIDs), and this is a public repo. Only the settings
# you actually tune are kept; Vivaldi fills in defaults for the rest when
# 05-dotfiles-copy.sh seeds a fresh profile from this file. To capture a
# new setting, find its key with
#   jq 'paths|map(tostring)|join(".")' ~/.config/vivaldi/Default/Preferences
# and add its top-level (or vivaldi.<key>) section below.
log "Extracting allowlisted settings from Preferences..."
python3 -I - "$VIVALDI_PROFILE/Preferences" "$DEST/Preferences" <<'PY'
import json, sys
TOP = ["default_search_provider", "default_search_provider_data",
       "intl", "spellcheck", "webkit"]
VIVALDI = ["address_bar", "appearance", "auto_hide", "bookmarks",
           "chained_commands", "context_dialogs", "downloads", "layouts",
           "panels", "privacy", "quick_commands", "settings", "startpage",
           "startup", "system", "tabs", "theme", "themes", "toolbars",
           "translate", "workspaces"]
src, dest = sys.argv[1:]
with open(src) as f:
    prefs = json.load(f)
out = {k: prefs[k] for k in TOP if k in prefs}
viv = prefs.get("vivaldi", {})
out["vivaldi"] = {k: viv[k] for k in VIVALDI if k in viv}
with open(dest, "w") as f:
    json.dump(out, f, indent=2, sort_keys=True)
    f.write("\n")
PY
log "Wrote $DEST/Preferences"

if [[ -f "$VIVALDI_PROFILE/Bookmarks" ]]; then
    cp "$VIVALDI_PROFILE/Bookmarks" "$DEST/Bookmarks"
    log "Wrote $DEST/Bookmarks"
else
    log "No Bookmarks file found, skipping."
fi

log "Capture complete. Review the diff in config/vivaldi/ before committing."
log "Extension IDs are NOT auto-captured -- edit config/vivaldi/extensions.txt by hand."
log "Bookmarks are copied whole: this is a public repo, so prune anything private first."
