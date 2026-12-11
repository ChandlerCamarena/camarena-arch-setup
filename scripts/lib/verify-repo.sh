#!/usr/bin/env bash
# verify-repo.sh - repo-level sanity checks, NOT part of install.sh.
# Run manually or via the pre-commit hook before committing.
set -uo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT" || exit 1
fail=0
log()   { echo "[verify-repo] $*"; }
error() { echo "[verify-repo] ERROR: $*" >&2; fail=1; }
warn()  { echo "[verify-repo] WARN:  $*" >&2; }

log "Checking every source in scripts/lib/dotfiles.sh actually exists..."
missing=0
# shellcheck source=dotfiles.sh
CAS_ALL_DOTFILES=1 source scripts/lib/dotfiles.sh
for entry in "${DOTFILE_DIRS[@]}" "${DRIFT_SCAN_DIRS[@]}"; do
    src="$(dotfile_src "$entry")"
    [[ -d "config/$src" ]] || { error "missing config/$src/ (scripts/lib/dotfiles.sh)"; missing=1; }
done
for entry in "${DOTFILE_FILES[@]}"; do
    src="$(dotfile_src "$entry")"
    [[ -f "config/$src" ]] || { error "missing config/$src (scripts/lib/dotfiles.sh)"; missing=1; }
done
[[ "$missing" -eq 0 ]] && log "  all dotfile sources present."

log "Checking every listed package exists in the official repos (no AUR)..."
if command -v pacman &>/dev/null; then
    # Names from the local sync databases (core, extra, multilib if enabled);
    # anything else is AUR, a typo, or a package that was dropped upstream.
    official="$(pacman -Slq)"
    unknown=0
    for pkglist in packages/base.txt packages/profiles/*.txt; do
        while read -r pkg; do
            if ! grep -qxF "$pkg" <<<"$official"; then
                error "$pkg ($pkglist) is not in any official repo (AUR? typo? multilib not enabled?)"
                unknown=1
            fi
        done < <(grep -vE '^\s*#|^\s*$' "$pkglist")
    done
    [[ "$unknown" -eq 0 ]] && log "  all listed packages are official."
else
    warn "pacman not available, skipping official-repo check."
fi

log "Checking hosts/*.conf only name existing profiles..."
for conf in hosts/*.conf; do
    [[ -f "$conf" ]] || continue
    for p in $(sed -n 's/^skip=//p' "$conf" | tr ',' ' '); do
        [[ -f "packages/profiles/$p.txt" ]] || error "$conf skips '$p', but packages/profiles/$p.txt doesn't exist"
    done
done

log "Checking README stage range matches the actual scripts/ directory..."
highest="$(basename "$(ls scripts/0*.sh 2>/dev/null | sort | tail -1)" 2>/dev/null | cut -c1-2)"
if [[ -n "$highest" ]]; then
    if ! grep -q "\`00\`–\`${highest}\`" README.md; then
        error "README doesn't say \`00\`-\`${highest}\` — highest actual stage is ${highest}, Structure section is stale"
    else
        log "  README stage range matches (00-${highest})."
    fi
fi

log "Checking every scripts/0*.sh is executable and has set -euo pipefail..."
for s in scripts/0*.sh; do
    [[ -x "$s" ]] || warn "$s is not executable (chmod +x)"
    head -n3 "$s" | grep -q 'set -euo pipefail' || error "$s missing 'set -euo pipefail'"
done

log "Checking every rice (config/rices/README.md)..."
# Live paths the base dotfiles deploy, so a rice's config/ can't claim one:
# update.sh copies through a symlink and would overwrite the rice's file.
declare -A base_dest=()
for entry in "${DOTFILE_DIRS[@]}"; do
    src="$(dotfile_src "$entry")"
    while IFS= read -r f; do
        base_dest["$(dotfile_dest "$entry")/$f"]=1
    done < <(git ls-files -- "config/$src" | sed "s|^config/$src/||")
done
for entry in "${DOTFILE_FILES[@]}"; do
    base_dest["$(dotfile_dest "$entry")"]=1
done
for rice in config/rices/*/; do
    rice="${rice%/}"
    name="${rice##*/}"
    [[ "$name" == scripts ]] && continue
    [[ -f "$rice/theme.json" ]]    || { error "$rice has no theme.json"; continue; }
    [[ -f "$rice/wallpaper.png" ]] || error "$rice has no wallpaper.png"
    jq empty "$rice/theme.json" 2>/dev/null || error "$rice/theme.json is not valid JSON"
    [[ -e "$rice/apply.sh" && ! -x "$rice/apply.sh" ]] && error "$rice/apply.sh is not executable"
    if [[ -d "$rice/templates" ]]; then
        for t in "$rice"/templates/*; do
            case "${t##*/}" in
                gtk-template.css|libadwaita.css|hyprlock.conf.template|rice.css.tpl) ;;
                *) error "$t: no generator reads this template name" ;;
            esac
        done
    fi
    if [[ -d "$rice/config" ]]; then
        while IFS= read -r -d '' f; do
            live="$HOME/.config/${f#"$rice"/config/}"
            [[ -n "${base_dest[$live]:-}" ]] \
                && error "$f collides with a base dotfile deployed to $live (scripts/lib/dotfiles.sh)"
        done < <(find "$rice/config" -type f -print0)
    fi
done

if [[ "$fail" -ne 0 ]]; then
    log "FAILED — fix the above before committing."
    exit 1
fi
log "All checks passed."
