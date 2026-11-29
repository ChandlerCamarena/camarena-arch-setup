#!/usr/bin/env bash
# Read-only. Compares this machine's dotfiles against the repo, both ways.
#   STALE         live = an older committed version; repo has moved on
#   LOCAL-EDIT    live matches no committed version, repo untouched since clone
#   CONFLICT      live matches no committed version AND repo changed it since clone
#   MISSING       in repo, not deployed here
#   OLD-PATH      live file at a path the repo used to ship (renamed/removed)
#   LIVE-ONLY     live file in a repo-managed directory the repo has never had
#   UNMANAGED     top-level ~/.config entry the repo doesn't manage and
#                 tools/drift-ignore.txt doesn't list as app state
# Run before update.sh on a machine where config may have been edited in
# place: LOCAL-EDIT and CONFLICT are what update.sh would move aside.
# What's managed comes from scripts/lib/dotfiles.sh, the same list
# 05-dotfiles-copy.sh deploys from.
# Usage: tools/drift-check.sh [-d]   (-d: diff repo -> live for LOCAL-EDIT/CONFLICT)
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHOW_DIFF="${1:-}"
declare -A n=()
source "$REPO/scripts/lib/dotfiles.sh"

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

is_runtime() {
    local p=$1 pat
    for pat in "${DRIFT_RUNTIME[@]}"; do
        # shellcheck disable=SC2053  # glob match on purpose
        [[ $p == $pat ]] && return 0
    done
    return 1
}

# Repo -> live: every managed file
for entry in "${DOTFILE_DIRS[@]}"; do
    pair "config/$(dotfile_src "$entry")" "$(dotfile_dest "$entry")"
done
for entry in "${DOTFILE_FILES[@]}"; do
    check "config/$(dotfile_src "$entry")" "$(dotfile_dest "$entry")"
done

# Live -> repo: files in managed directories the repo doesn't ship
declare -A seen=()
for entry in "${DOTFILE_DIRS[@]}" "${DRIFT_SCAN_DIRS[@]}"; do
    src=$(dotfile_src "$entry"); live=$(dotfile_dest "$entry")
    [[ -d $live ]] || continue
    while IFS= read -r -d '' rel; do
        path="$live/$rel"
        [[ -n ${seen[$path]:-} ]] && continue
        seen[$path]=1
        is_runtime "$path" && continue
        r="config/$src/$rel"
        [[ -e $REPO/$r ]] && continue
        git -C "$REPO" check-ignore -q "$r" && continue
        if [[ -n $(git -C "$REPO" log --all --format=%h -1 -- "$r") ]]; then
            report OLD-PATH "$path"
        else
            report LIVE-ONLY "$path"
        fi
    done < <(cd "$live" && find . -type f -not -name '*.bak.*' -printf '%P\0')
done

# Everything else in ~/.config: managed by the repo, known app state, or
# something you configured by hand that the repo doesn't know about yet.
declare -A managed_top=()
for entry in "${DOTFILE_DIRS[@]}" "${DOTFILE_FILES[@]}" "${DRIFT_SCAN_DIRS[@]}"; do
    d=$(dotfile_dest "$entry")
    [[ $d == "$HOME/.config/"* ]] || continue
    d=${d#"$HOME/.config/"}
    managed_top[${d%%/*}]=1
done
mapfile -t ignore_pats < <(grep -vE '^\s*#|^\s*$' "$REPO/tools/drift-ignore.txt" 2>/dev/null)
while IFS= read -r -d '' top; do
    [[ -n ${managed_top[$top]:-} ]] && continue
    for pat in "${ignore_pats[@]}"; do
        # shellcheck disable=SC2053
        [[ $top == $pat ]] && continue 2
    done
    report UNMANAGED "$HOME/.config/$top"
done < <(cd "$HOME/.config" && find . -mindepth 1 -maxdepth 1 -not -name '*.bak.*' -printf '%P\0' | sort -z)

echo "== summary:"
for k in SAME STALE LOCAL-EDIT CONFLICT MISSING OLD-PATH LIVE-ONLY UNMANAGED; do
    printf '   %-13s %s\n' "$k" "${n[$k]:-0}"
done
echo "   .bak files    $(find "$HOME/.config" "$HOME/.ssh" -name '*.bak.*' 2>/dev/null | wc -l)"
