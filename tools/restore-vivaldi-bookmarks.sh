#!/usr/bin/env bash
# restore-vivaldi-bookmarks.sh - decrypt config/vivaldi/Bookmarks.age into
# the live Vivaldi profile. Run by hand to bring an existing profile in line
# with the repo; 05-dotfiles-copy.sh also runs it when it seeds a fresh
# profile. The repo copy wins: the live Bookmarks file is replaced (kept as
# Bookmarks.bak.<epoch>), not merged.
#
# Bookmarks are age-encrypted to the SSH public key(s) in
# config/vivaldi/bookmarks.recipients, so only a machine holding one of the
# matching private keys can read them. The private key is ~/.ssh/github
# unless CAS_AGE_IDENTITY says otherwise; age asks for its passphrase.
#   Usage: tools/restore-vivaldi-bookmarks.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../scripts/lib/common.sh"

SRC="$SCRIPT_DIR/../config/vivaldi/Bookmarks.age"
IDENTITY="${CAS_AGE_IDENTITY:-$HOME/.ssh/github}"
PROFILE="$HOME/.config/vivaldi/Default"

[[ -f "$SRC" ]] || { log "No $SRC in the repo, nothing to restore."; exit 0; }
command -v age &>/dev/null || { err "age is not installed (it's in packages/base.txt)."; exit 1; }
[[ -f "$IDENTITY" ]] || { err "No private key at $IDENTITY. Set CAS_AGE_IDENTITY, or add this machine's public key to config/vivaldi/bookmarks.recipients and re-capture on a machine that can decrypt."; exit 1; }
# Vivaldi rewrites Bookmarks on exit, which would undo the restore.
if pgrep -x vivaldi-bin &>/dev/null; then
    err "Vivaldi is running. Quit it fully (pgrep -x vivaldi-bin prints nothing) and retry."
    exit 1
fi

mkdir -p "$PROFILE"
tmp="$(mktemp "$PROFILE/.Bookmarks.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
log "Decrypting bookmarks with $IDENTITY..."
age -d -i "$IDENTITY" -o "$tmp" "$SRC"
# Never put a truncated or wrong file in place of real bookmarks.
python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); assert "roots" in d' "$tmp" \
    || { err "Decrypted file is not a Vivaldi Bookmarks file, live bookmarks left untouched."; exit 1; }

if [[ -f "$PROFILE/Bookmarks" ]]; then
    if cmp -s "$tmp" "$PROFILE/Bookmarks"; then
        log "Live bookmarks already match the repo."
        exit 0
    fi
    cp --preserve=mode "$PROFILE/Bookmarks" "$PROFILE/Bookmarks.bak.$(date +%s)"
fi
chmod 600 "$tmp"
mv "$tmp" "$PROFILE/Bookmarks"
trap - EXIT
log "Restored bookmarks into $PROFILE/Bookmarks."
