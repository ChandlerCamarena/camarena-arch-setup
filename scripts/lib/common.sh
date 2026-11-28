#!/usr/bin/env bash
# common.sh - shared functions for all install stages
# sourced, not executed directly

log() {
    echo "[$(date +%H:%M:%S)] $*"
}

err() {
    echo "[$(date +%H:%M:%S)] ERROR: $*" >&2
}

require_not_root() {
    if [[ "$EUID" -eq 0 ]]; then
        err "Do not run this as root. Run as your normal user; sudo is invoked internally where needed."
        exit 1
    fi
}

require_arch() {
    if [[ ! -f /etc/arch-release ]]; then
        err "This script targets Arch Linux only. /etc/arch-release not found."
        exit 1
    fi
}

profile_active() {
    local target="$1"
    [[ " ${CAS_PROFILES:-} " == *" $target "* ]]
}

backup_if_exists() {
    local target="$1"
    if [[ -e "$target" && ! -L "$target" ]]; then
        local backup
        backup="${target}.bak.$(date +%s)"
        log "Backing up existing $target -> $backup"
        mv "$target" "$backup"
    elif [[ -L "$target" ]]; then
        rm "$target"
    fi
}

# Every file copy_plain/copy_templated installs is recorded here with the
# sha256 it had when installed ("<sha256>  <path>", sha256sum's format).
# A live file whose hash still matches is repo-owned: overwritten (or
# pruned once the repo stops shipping it) without a .bak. One whose hash
# no longer matches was edited in place since: it is moved aside to
# <file>.bak.<epoch> first and listed at the end of the run, so a live
# edit is never silently lost. Manifests from before hashes were recorded
# (bare paths) carry no hash, so those files are treated as unrecorded:
# backed up if they differ from the repo, left alone if identical.
MANIFEST_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/camarena-arch-setup"
MANIFEST="$MANIFEST_DIR/managed-files"
MANIFEST_NEW="$MANIFEST_DIR/managed-files.new"
PRESERVED="$MANIFEST_DIR/preserved-edits"

declare -gA MANAGED_HASH=()

begin_managed() {
    mkdir -p "$MANIFEST_DIR"
    : > "$MANIFEST_NEW"
    : > "$PRESERVED"
    MANAGED_HASH=()
    local line
    [[ -f "$MANIFEST" ]] || return 0
    while IFS= read -r line; do
        if [[ $line =~ ^[0-9a-f]{64}\ \ (.+)$ ]]; then
            MANAGED_HASH["${BASH_REMATCH[1]}"]="${line:0:64}"
        fi
    done < "$MANIFEST"
}

file_hash() {
    sha256sum -- "$1" | cut -d' ' -f1
}

# True if $1 is exactly what the last run installed there.
unchanged_since_install() {
    local recorded="${MANAGED_HASH[$1]:-}"
    [[ -n "$recorded" && "$recorded" == "$(file_hash "$1")" ]]
}

preserve_edit() {
    local target="$1"
    backup_if_exists "$target"
    echo "$target" >> "$PRESERVED"
}

# Back up $dest only if it holds something we'd lose: not untouched since
# we installed it, and not already identical to what replaces it.
backup_unless_managed() {
    local new="$1" dest="$2"
    if [[ -L "$dest" ]]; then
        rm "$dest"
    elif [[ -e "$dest" ]] && ! cmp -s "$new" "$dest" && ! unchanged_since_install "$dest"; then
        preserve_edit "$dest"
    fi
}

install_file() {
    local new="$1" dest="$2"
    mkdir -p "$(dirname "$dest")"
    backup_unless_managed "$new" "$dest"
    # Mode from the repo, so a script's executable bit is set (and kept in
    # sync) without per-file chmod lines
    cp --preserve=mode "$new" "$dest"
    printf '%s  %s\n' "$(file_hash "$dest")" "$dest" >> "$MANIFEST_NEW"
}

# Files under directory $1, NUL-separated, relative to it. Inside a git
# checkout: tracked plus untracked-but-not-ignored (so work in progress is
# included, __pycache__ and generated theme outputs are not). Plain find
# otherwise.
list_files() {
    local dir="$1"
    if git -C "$dir" rev-parse --is-inside-work-tree &>/dev/null; then
        git -C "$dir" ls-files -z --cached --others --exclude-standard -- .
    else
        (cd "$dir" && find . -type f -printf '%P\0')
    fi
}

copy_plain() {
    local src="$1" dest="$2" f
    if [[ -d "$src" ]]; then
        # File by file, so things in $dest the repo doesn't ship
        # (oh-my-zsh, shell history) stay put instead of the whole
        # directory being moved aside.
        src="${src%/.}"
        while IFS= read -r -d '' f; do
            # ls-files still lists tracked files deleted from the working tree
            [[ -f "$src/$f" ]] || continue
            install_file "$src/$f" "$dest/$f"
        done < <(list_files "$src")
    else
        install_file "$src" "$dest"
    fi
    log "Copied $src -> $dest"
}

copy_templated() {
    local src="$1" dest="$2" tmp
    tmp="$(mktemp)"
    sed "s|__HOME__|$HOME|g" "$src" > "$tmp"
    install_file "$tmp" "$dest"
    rm -f "$tmp"
    log "Copied (templated) $src -> $dest"
}

# Delete files the last run installed that this run didn't, i.e. ones
# removed from the repo since. Only regular files still byte-identical to
# what was installed: an edited one is moved aside instead, and symlinks
# (the active rice) and anything never recorded are left alone. Then
# report every live edit this run moved aside.
prune_managed() {
    local f
    declare -A installed_now=()
    while IFS= read -r f; do
        installed_now["${f:66}"]=1
    done < "$MANIFEST_NEW"

    for f in "${!MANAGED_HASH[@]}"; do
        [[ -n "${installed_now[$f]:-}" ]] && continue
        [[ -f "$f" && ! -L "$f" ]] || continue
        if unchanged_since_install "$f"; then
            log "Removing $f (no longer in repo)"
            rm -- "$f"
            rmdir -p --ignore-fail-on-non-empty "$(dirname "$f")" 2>/dev/null || true
        else
            log "Not removing $f: no longer in repo, but edited since install"
            preserve_edit "$f"
        fi
    done

    sort -u "$MANIFEST_NEW" > "$MANIFEST"
    rm -f "$MANIFEST_NEW"

    if [[ -s "$PRESERVED" ]]; then
        log "WARNING: $(wc -l < "$PRESERVED") live file(s) differed from both the repo and what"
        log "was last installed, so they were moved aside to <file>.bak.<epoch>."
        log "Port what you want into the repo and commit (tools/drift-check.sh"
        log "finds such edits before an update):"
        sed 's/^/    /' "$PRESERVED"
    fi
}

command_exists() {
    command -v "$1" &>/dev/null
}
