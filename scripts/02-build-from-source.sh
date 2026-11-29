#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"
require_not_root

source "$SCRIPT_DIR/lib/sources.sh"

# Every source here is pinned in packages/sources.txt; a rebuild happens when
# the pin differs from what was last built (the .last-built-commit marker).

QS_SRC_DIR="$HOME/.local/src/quickshell"
QS_BUILD_MARKER="$QS_SRC_DIR/.last-built-commit"
QS_PIN="$(source_get quickshell pin)"
# Quickshell builds against Qt's private API, so a Qt update can break the
# installed binary even at the same pin: rebuild when either changes.
# It links pacman's cpptrace (base.txt) the same way, so that counts too.
QS_BUILD_ID="$QS_PIN qt6-base=$(pacman -Q qt6-base | cut -d' ' -f2) cpptrace=$(pacman -Q cpptrace | cut -d' ' -f2)"
if [[ "$(cat "$QS_BUILD_MARKER" 2>/dev/null)" != "$QS_BUILD_ID" ]]; then
    source_checkout quickshell "$QS_SRC_DIR"
    log "Building QuickShell @ ${QS_PIN:0:12}..."
    cd "$QS_SRC_DIR"
    # Older builds used -DVENDOR_CPPTRACE=ON, which fetched cpptrace (plus
    # libdwarf and zstd) and installed their headers, static libs and cmake
    # files into /usr/local next to Quickshell. Those shadow pacman's copies
    # for find_package, so remove them using the previous install manifest:
    # Quickshell itself puts only these four files under /usr/local.
    if [[ -f build/install_manifest.txt ]]; then
        mapfile -t vendored < <(grep '^/usr/local/' build/install_manifest.txt \
            | grep -vxE '/usr/local/(bin/quickshell|share/applications/org\.quickshell\.desktop|share/icons/hicolor/scalable/apps/org\.quickshell\.svg)' || true)
        if (( ${#vendored[@]} )); then
            log "Removing ${#vendored[@]} vendored cpptrace/libdwarf/zstd files from /usr/local..."
            sudo rm -f "${vendored[@]}"
            # Empty parent dirs, stopping at the top-level ones pacman's
            # filesystem package owns (/usr/local/lib etc.).
            for f in "${vendored[@]}"; do
                d="$(dirname "$f")"
                while [[ "$d" == /usr/local/*/* ]] && sudo rmdir "$d" 2>/dev/null; do
                    d="$(dirname "$d")"
                done
            done
        fi
    fi
    # Fresh configure: a cached VENDOR_CPPTRACE or _deps tree from an old
    # build dir would otherwise carry over.
    rm -rf build
    # System cpptrace: Quickshell's configure step test-runs it and fails
    # loudly if it lacks libunwind (Arch's links it), leaving the old binary.
    cmake -B build -GNinja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr/local \
        -DINSTALL_QMLDIR=/usr/lib/qt6/qml \
        -DVENDOR_CPPTRACE=OFF
    cmake --build build
    sudo cmake --install build
    echo "$QS_BUILD_ID" > "$QS_BUILD_MARKER"
    cd "$SCRIPT_DIR"
    log "QuickShell built and installed."
else
    log "QuickShell already at pinned ${QS_PIN:0:12}."
fi

log "Installing grimblast (single script from hyprwm/contrib, AUR-only otherwise)..."
mkdir -p "$HOME/.local/bin"
curl -fsSL "https://raw.githubusercontent.com/hyprwm/contrib/$(source_get contrib pin)/grimblast/grimblast" \
    -o "$HOME/.local/bin/grimblast"
chmod +x "$HOME/.local/bin/grimblast"

XPADNEO_SRC_DIR="$HOME/.local/src/xpadneo"
XPADNEO_BUILD_MARKER="$XPADNEO_SRC_DIR/.last-built-commit"
XPADNEO_PIN="$(source_get xpadneo pin)"
# capture first: grep -q on a pipe under pipefail, see 04-fonts.sh
# Every registration, as "<module>/<version>" (first field of dkms status).
# Older installs left some under mangled names like
# hid-xpadneo-v0.11-pre-63/g3acca9f, which uninstall.sh doesn't know about
# and which then fail to build on every new kernel.
mapfile -t xpadneo_regs < <(sudo dkms status | grep '^hid-xpadneo' | cut -d, -f1 | sort -u || true)
if (( ${#xpadneo_regs[@]} == 1 )) && [[ "$(cat "$XPADNEO_BUILD_MARKER" 2>/dev/null)" == "$XPADNEO_PIN" ]]; then
    log "xpadneo DKMS module already at pinned ${XPADNEO_PIN:0:12}."
else
    if (( ${#xpadneo_regs[@]} )); then
        log "Removing ${#xpadneo_regs[@]} old xpadneo DKMS registration(s) before installing ${XPADNEO_PIN:0:12}..."
        (cd "$XPADNEO_SRC_DIR" && sudo ./uninstall.sh) || err "xpadneo uninstall.sh failed or not present; removing registrations directly."
        mapfile -t xpadneo_regs < <(sudo dkms status | grep '^hid-xpadneo' | cut -d, -f1 | sort -u || true)
        for reg in "${xpadneo_regs[@]}"; do
            log "  dkms remove $reg"
            sudo dkms remove "$reg" --all
        done
    fi
    source_checkout xpadneo "$XPADNEO_SRC_DIR" --with-tags
    log "Installing xpadneo (Xbox controller DKMS driver, AUR-only otherwise) via its own install script..."
    (cd "$XPADNEO_SRC_DIR" && sudo ./install.sh)
    echo "$XPADNEO_PIN" > "$XPADNEO_BUILD_MARKER"
fi

# ---------------------------------------------------------------------------
# Profile-specific build-from-source steps. Base builds above always run.
# Each active profile's scripts/lib/builds/<profile>.sh, if present, is
# sourced and its run_<profile>_builds function is called.
BUILD_LIB_DIR="$SCRIPT_DIR/lib/builds"

for profile in ${CAS_PROFILES:-}; do
    profile_build_script="$BUILD_LIB_DIR/${profile}.sh"
    if [[ -f "$profile_build_script" ]]; then
        log "Running build-from-source steps for profile: $profile"
        # shellcheck source=/dev/null  # one of scripts/lib/builds/*.sh
        source "$profile_build_script"
        "run_${profile}_builds"
    fi
done

log "Build-from-source stage complete."
