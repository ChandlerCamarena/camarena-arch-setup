#!/usr/bin/env bash
# Read-only. Classifies every repo-managed dotfile on this machine.
#   STALE         live = an older committed version; repo has moved on
#   LOCAL-EDIT    live matches no committed version, repo untouched since clone
#   CONFLICT      live matches no committed version AND repo changed it since clone
#   MISSING       in repo, not deployed here
#   OLD-PATH      live file at a path the repo used to ship (renamed/removed)
#   LIVE-ONLY     live file the repo has never had
# Run before update.sh on a machine where config may have been edited in
# place: LOCAL-EDIT and CONFLICT are what update.sh would move aside.
# The directory mapping mirrors scripts/05-dotfiles-copy.sh; keep in sync.
# Usage: tools/drift-check.sh [-d]   (-d: diff repo -> live for LOCAL-EDIT/CONFLICT)
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHOW_DIFF="${1:-}"
declare -A n=()

clone_epoch=$(stat -c %W "$REPO/.git")
[[ $clone_epoch -gt 0 ]] || clone_epoch=$(git -C "$REPO" log --reverse --format=%ct | head -1)
manifest="${XDG_STATE_HOME:-$HOME/.local/state}/camarena-arch-setup/managed-files"
echo "== host:     $(uname -n)"
echo "== repo:     $(git -C "$REPO" rev-parse --short HEAD) on $(git -C "$REPO" rev-parse --abbrev-ref HEAD)"
echo "== cloned:   $(date -d "@$clone_epoch" '+%F %R')"
if [[ -f $manifest ]]; then
    echo "== manifest: present ($(wc -l < "$manifest") files, $(date -r "$manifest" '+%F %R'))"
else
    echo "== manifest: absent"
fi

report() { printf '%-13s %s\n' "$1" "$2"; n[$1]=$(( ${n[$1]:-0} + 1 )); }

# $1 = path relative to repo root, $2 = live path
check() {
    local rel=$1 dest=$2 blob
    [[ -L $dest ]] && return
    if [[ ! -e $dest ]]; then report MISSING "$dest"; return; fi
    cmp -s "$REPO/$rel" "$dest" && { n[SAME]=$(( ${n[SAME]:-0} + 1 )); return; }
    blob=$(git -C "$REPO" hash-object "$dest")
    if git -C "$REPO" log --follow --raw --no-abbrev --format= -- "$rel" \
         | awk '{print $4}' | grep -qx "$blob"; then
        report STALE "$dest"
        return
    fi
    if [[ -n $(git -C "$REPO" log --since="@$clone_epoch" --format=%h -- "$rel") ]]; then
        report CONFLICT "$dest"
    else
        report LOCAL-EDIT "$dest"
    fi
    [[ $SHOW_DIFF == -d ]] && diff -u "$REPO/$rel" "$dest" | sed 's/^/    /'
}

pair() {
    local srel=$1 d=$2 f
    [[ -d $REPO/$srel ]] || return
    while IFS= read -r -d '' f; do
        [[ -f $REPO/$srel/$f ]] && check "$srel/$f" "$d/$f"
    done < <(git -C "$REPO/$srel" ls-files -z --cached --others --exclude-standard -- .)
}

# Same mapping as scripts/05-dotfiles-copy.sh
for dir in quickshell hypr kitty nvim rofi Thunar gtk-3.0 gtk-4.0 git zsh rices; do
    pair "config/$dir" "$HOME/.config/$dir"
done
pair  config/rgb/profiles                "$HOME/.config/rgb/profiles"
check config/rgb/rgb.py                  "$HOME/.config/rgb/rgb.py"
check config/rgb/rgb                     "$HOME/.local/bin/rgb"
check config/systemd/user/openrgb.service "$HOME/.config/systemd/user/openrgb.service"
check config/mimeapps.list               "$HOME/.config/mimeapps.list"
pair  config/environment.d               "$HOME/.config/environment.d"

# Live files the repo doesn't currently ship. zsh/git/rices skipped:
# oh-my-zsh, history, .active and other runtime state live there.
for dir in quickshell hypr kitty nvim rofi Thunar; do
    live="$HOME/.config/$dir"
    [[ -d $live ]] || continue
    while IFS= read -r -d '' rel; do
        r="config/$dir/$rel"
        [[ -e $REPO/$r ]] && continue
        git -C "$REPO" check-ignore -q "$r" && continue
        if [[ -n $(git -C "$REPO" log --all --format=%h -1 -- "$r") ]]; then
            report OLD-PATH "$live/$rel"
        else
            report LIVE-ONLY "$live/$rel"
        fi
    done < <(cd "$live" && find . -type f -not -name '*.bak.*' -printf '%P\0')
done

echo "== summary:"
for k in SAME STALE LOCAL-EDIT CONFLICT MISSING OLD-PATH LIVE-ONLY; do
    printf '   %-13s %s\n' "$k" "${n[$k]:-0}"
done
echo "   .bak files    $(find "$HOME/.config" -name '*.bak.*' 2>/dev/null | wc -l)"
