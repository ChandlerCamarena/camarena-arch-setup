#!/usr/bin/env bash
# capture-vivaldi.sh - manual tool, NOT run by install.sh.
# Run this by hand whenever you want the repo's tracked Vivaldi config
# to reflect your current live browser tuning. Overwrites
# config/vivaldi/Preferences in the repo working tree (and Bookmarks only
# with --bookmarks: the repo is public and bookmark URLs can carry tokens).
# Review the diff and commit deliberately, don't blind-commit.
#   Usage: tools/capture-vivaldi.sh [--bookmarks]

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
import json, os, sys
TOP = ["default_search_provider", "default_search_provider_data",
       "intl", "spellcheck", "webkit"]
VIVALDI = ["address_bar", "appearance", "auto_hide", "bookmarks",
           "chained_commands", "context_dialogs", "downloads", "layouts",
           "panels", "privacy", "quick_commands", "settings", "startpage",
           "startup", "status_bar", "system", "tabs", "theme", "themes", "toolbars",
           "translate", "workspaces"]
src, dest = sys.argv[1:]
with open(src) as f:
    prefs = json.load(f)
out = {k: prefs[k] for k in TOP if k in prefs}
viv = prefs.get("vivaldi", {})
out["vivaldi"] = {k: viv[k] for k in VIVALDI if k in viv}
# Owned by config/hypr/scripts/vivaldi/vivaldi-rice.sh, which rewrites them
# from the active rice on every launch. Captured, they'd pin one rice's
# colors and an absolute /home/<user> path into the repo.
v = out["vivaldi"]
v.get("appearance", {}).pop("css_ui_mods_directory", None)
themes = v.get("themes", {})
if "user" in themes:
    themes["user"] = [t for t in themes["user"] if t.get("id") != "rice-managed"]
if themes.get("current") == "rice-managed":
    themes.pop("current")
v.get("theme", {}).pop("schedule", None)
# Last line of defence for a public repo: no home paths, no username.
text = json.dumps(out)
home, user = os.path.expanduser("~"), os.environ.get("USER", "")
for needle in filter(None, [home, "/home/", user]):
    if needle in text:
        sys.exit(f"capture-vivaldi: refusing to write, {needle!r} appears in the "
                 "captured settings. Locate it with: grep -o '.\\{60\\}"
                 f"{needle}' ~/.config/vivaldi/Default/Preferences, then drop or "
                 "strip that key here.")
with open(dest, "w") as f:
    json.dump(out, f, indent=2, sort_keys=True)
    f.write("\n")
PY
log "Wrote $DEST/Preferences"

if [[ "${1:-}" != --bookmarks ]]; then
    log "Bookmarks not captured (pass --bookmarks to copy them, whole, into a public repo)."
elif [[ -f "$VIVALDI_PROFILE/Bookmarks" ]]; then
    cp "$VIVALDI_PROFILE/Bookmarks" "$DEST/Bookmarks"
    log "Wrote $DEST/Bookmarks"
else
    log "No Bookmarks file found, skipping."
fi

log "Capture complete. Review the diff in config/vivaldi/ before committing."
log "Extension IDs are NOT auto-captured -- edit config/vivaldi/extensions.txt by hand."
