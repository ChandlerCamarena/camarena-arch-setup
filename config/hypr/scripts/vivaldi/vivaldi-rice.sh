#!/usr/bin/env bash
# vivaldi-rice.sh: makes Vivaldi follow the active rice.
#
#   setup    one-time per machine: enable CSS mods, point Vivaldi at
#            ~/.config/vivaldi-mods, hide the status bar, then render +
#            apply. Needs an existing profile (launch Vivaldi once) and
#            Vivaldi closed.
#   render   regenerate everything from theme.json (switch.sh runs this,
#            so every rice switch and every update.sh does too):
#              ~/.config/vivaldi-mods/rice.css        UI mod
#              ~/.config/vivaldi-mods/darkreader.json Dark Reader settings
#              ~/.local/share/applications/vivaldi-stable.desktop launcher
#            then apply the Vivaldi theme if Vivaldi is closed, otherwise
#            notify (or restart it, if VIVALDI_RICE_RESTART=1).
#   apply    write the rice's Vivaldi theme into Preferences. Vivaldi must
#            be closed, because it rewrites Preferences on exit.
#   launch   apply (if Vivaldi is closed), then start Vivaldi. The .desktop
#            override and the Hyprland bind point here, so every cold start
#            picks up the rice.
#   inspect  start Vivaldi with UI devtools enabled, for fixing selectors.
#   status   show what is configured.
#
# Env overrides: VIVALDI_CONFIG (default ~/.config/vivaldi),
# VIVALDI_PROFILE (default Default), VIVALDI_BIN, VIVALDI_RICE_RESTART=1.
set -euo pipefail

NAME="vivaldi-rice.sh"
SELF="$(readlink -f "${BASH_SOURCE[0]}")"
RENDER="$HOME/.config/hypr/scripts/generation/render-template.sh"
THEME_JSON="$HOME/.config/hypr/theme.json"
MODS_DIR="$HOME/.config/vivaldi-mods"
ACTIVE_FILE="$HOME/.config/rices/.active"
PROFILE_ROOT="${VIVALDI_CONFIG:-$HOME/.config/vivaldi}"
PROFILE="${VIVALDI_PROFILE:-Default}"
LOCAL_STATE="$PROFILE_ROOT/Local State"
PREFS="$PROFILE_ROOT/$PROFILE/Preferences"
DESKTOP_SRC="/usr/share/applications/vivaldi-stable.desktop"
DESKTOP_DST="$HOME/.local/share/applications/vivaldi-stable.desktop"
THEME_ID="rice-managed"

log()  { printf '%s: %s\n' "$NAME" "$*"; }
warn() { printf '%s: warning: %s\n' "$NAME" "$*" >&2; }
die()  { printf '%s: error: %s\n' "$NAME" "$*" >&2; exit 1; }

need() { command -v "$1" >/dev/null || die "$1 not installed"; }
need jq

# jq helper shared by every generator: "#rrggbb" for a theme.json color,
# and a hard error (not "#null") when the rice doesn't define it.
JQ_HEX='def hex(k): "#" + ((.colors[k] // error("theme.json has no colors.\(k)")) | tostring | ltrimstr("#"));'

rice_name() {
  if [[ -s "$ACTIVE_FILE" ]]; then tr -d '[:space:]' < "$ACTIVE_FILE"; else echo default; fi
}

vivaldi_bin() {
  if [[ -n "${VIVALDI_BIN:-}" ]]; then echo "$VIVALDI_BIN"; return; fi
  command -v vivaldi-stable || command -v vivaldi || die "Vivaldi binary not found"
}

# The oldest vivaldi-bin process is the browser process; the rest are
# renderers/zygotes that it owns.
browser_pid() { pgrep -o -x vivaldi-bin 2>/dev/null || true; }
is_running()  { [[ -n "$(browser_pid)" ]]; }

require_closed() {
  is_running && die "Vivaldi is running. Quit it fully and retry."
  [[ -f "$LOCAL_STATE" ]] || die "'$LOCAL_STATE' not found. Launch Vivaldi once, quit, retry."
  [[ -f "$PREFS" ]]       || die "'$PREFS' not found. Set VIVALDI_PROFILE for a non-default profile."
}

# Edit a JSON file in place with a jq filter. Keeps a one-time pristine
# backup (*.rice-orig), validates output, and skips the write if nothing
# changed so Vivaldi's files are not churned on every launch.
json_edit() {
  local file="$1" filter="$2"; shift 2
  [[ -f "$file.rice-orig" ]] || cp "$file" "$file.rice-orig"
  local tmp; tmp="$(mktemp)"
  jq -c "$@" "$filter" "$file" > "$tmp" || { rm -f "$tmp"; die "jq failed on $file"; }
  jq -e . "$tmp" >/dev/null || { rm -f "$tmp"; die "invalid JSON produced for $file"; }
  if ! cmp -s <(jq -S . "$file") <(jq -S . "$tmp"); then
    cat "$tmp" > "$file"   # cat keeps the original inode, perms, owner
  fi
  rm -f "$tmp"
}

# ---------------------------------------------------------------------------
# Generators
# ---------------------------------------------------------------------------

render_css() {
  # The active rice's templates/rice.css.tpl wins over the shared one.
  local tpl="$MODS_DIR/rice.css.tpl"
  local own
  own="$(dirname "$(readlink -f "$THEME_JSON")")/templates/rice.css.tpl"
  [[ -f "$own" ]] && tpl="$own"
  "$RENDER" "$tpl" "$MODS_DIR/rice.css"
}

# Vivaldi theme object, same schema as the themes Vivaldi exports.
vivaldi_theme_json() {
  jq -c --arg id "$THEME_ID" --arg name "Rice: $(rice_name)" "$JQ_HEX"'
    {
      engineVersion: 1, version: 1, id: $id, name: $name, url: "",
      accentFromPage: false, accentOnWindow: false, accentSaturationLimit: 1,
      preferSystemAccent: false,
      alpha: 1, blur: 0, contrast: 0, dimBlurred: false,
      backgroundImage: "", backgroundPosition: "stretch",
      colorBg:          hex("bg"),
      colorFg:          hex("fg"),
      colorAccentBg:    hex("coral"),
      colorHighlightBg: hex("cyan"),
      colorWindowBg:    hex("bg_dark"),
      radius: (.layout.rounding // 0),
      simpleScrollbar: true,
      transparencyTabBar: false, transparencyTabs: false
    }' "$THEME_JSON"
}

# Dark Reader settings. If darkreader-base.json exists (your own export
# from Dark Reader, holding site lists etc.), only its .theme palette
# fields are replaced, so per-site settings survive rice switches.
render_darkreader() {
  local base="$MODS_DIR/darkreader-base.json" out="$MODS_DIR/darkreader.json"
  # Colors come from the rice and always win. Defaults only fill gaps, so
  # brightness/sepia/etc. set in darkreader-base.json are kept.
  local colors defaults
  colors="$(jq -c "$JQ_HEX"'
    {
      darkSchemeBackgroundColor:  hex("bg_float"),
      darkSchemeTextColor:        hex("fg"),
      lightSchemeBackgroundColor: hex("fg"),
      lightSchemeTextColor:       hex("bg_dark"),
      scrollbarColor:             hex("fg_subtle"),
      selectionColor:             hex("cyan"),
      fontFamily: .font.family
    }
    # A light rice ("mode": "light") keeps sites light: Dark Reader in
    # light mode, tinted with the rice palette instead of inverted.
    + (if .mode == "light" then {
        mode: 0,
        lightSchemeBackgroundColor: hex("bg_dark"),
        lightSchemeTextColor:       hex("fg")
      } elif .mode == "dark" then {mode: 1} else {} end)' "$THEME_JSON")"
  defaults='{
    "mode": 1, "brightness": 100, "contrast": 100, "grayscale": 0, "sepia": 0,
    "useFont": false, "textStroke": 0, "engine": "dynamicTheme", "stylesheet": "",
    "styleSystemControls": true, "darkColorScheme": "Default",
    "lightColorScheme": "Default", "immediateModify": false
  }'

  if [[ -f "$base" ]]; then
    jq --argjson c "$colors" --argjson d "$defaults" \
      '.theme = ($d + (.theme // {}) + $c)' "$base" > "$out"
  else
    jq -n --argjson c "$colors" --argjson d "$defaults" '{
      enabled: true, enabledByDefault: true,
      enabledFor: [], disabledFor: [],
      theme: ($d + $c), presets: [], customThemes: [],
      changeBrowserTheme: false, syncSettings: false, syncSitesFixes: true,
      fetchNews: false, previewNewDesign: false,
      enableForPDF: true, enableForProtectedPages: false,
      enableContextMenus: false, detectDarkTheme: true,
      automation: {enabled: false, mode: "", behavior: "OnOff"}
    }' > "$out"
  fi
  log "wrote $out"
}

# ---------------------------------------------------------------------------
# Applying to Vivaldi's profile
# ---------------------------------------------------------------------------

apply_prefs() {
  require_closed
  local theme; theme="$(vivaldi_theme_json)"

  # Flag that unhides Custom UI Modifications.
  json_edit "$LOCAL_STATE" '
    .browser //= {} |
    .browser.enabled_labs_experiments =
      ((.browser.enabled_labs_experiments // [])
        | map(select(startswith("vivaldi-css-mods@") | not))
        + ["vivaldi-css-mods@1"])'

  # Theme: replace our managed entry, select it, and turn off the
  # OS-driven schedule (default "system"), which would otherwise ignore
  # themes.current and pick the light/dark theme itself.
  json_edit "$PREFS" '
    .vivaldi //= {} |
    .vivaldi.appearance //= {} |
    .vivaldi.appearance.css_ui_mods_directory = $dir |
    .vivaldi.themes //= {} |
    .vivaldi.themes.user =
      ((.vivaldi.themes.user // []) | map(select(.id != $theme.id))) + [$theme] |
    .vivaldi.themes.current = $theme.id |
    .vivaldi.theme //= {} |
    .vivaldi.theme.simple_scrollbar = true |
    .vivaldi.theme.schedule //= {} |
    .vivaldi.theme.schedule.enabled = "off" |
    .vivaldi.theme.schedule.o_s = {light: $theme.id, dark: $theme.id}
  ' --arg dir "$MODS_DIR" --argjson theme "$theme"

  log "applied Vivaldi theme 'Rice: $(rice_name)'"
}

notify() {
  command -v notify-send >/dev/null && notify-send -a Rice "Vivaldi" "$1" || true
}

restart_vivaldi() {
  local pid; pid="$(browser_pid)"
  log "closing Vivaldi (pid $pid) to apply the rice"
  kill -TERM "$pid"
  for _ in $(seq 1 50); do is_running || break; sleep 0.2; done
  if is_running; then
    warn "Vivaldi did not exit within 10s, leaving it alone"
    notify "Restart Vivaldi to apply $(rice_name)"
    return
  fi
  apply_prefs
  if command -v uwsm >/dev/null; then
    setsid -f uwsm app -- "$SELF" launch >/dev/null 2>&1
  else
    setsid -f "$SELF" launch >/dev/null 2>&1
  fi
}

# Rebuilt on every render, not only at setup: it is a copy of the
# package's .desktop file, so it has to follow package updates and this
# script's own location.
install_desktop_override() {
  if [[ ! -f "$DESKTOP_SRC" ]]; then
    warn "$DESKTOP_SRC not found, skipping launcher override"
    return
  fi
  mkdir -p "$(dirname "$DESKTOP_DST")"
  local tmp; tmp="$(mktemp)"
  # Swap only the program on each Exec= line, keep its arguments
  # (%U, --incognito, --new-window).
  sed -E "s|^Exec=[^ ]+|Exec=$SELF launch|" "$DESKTOP_SRC" > "$tmp"
  if cmp -s "$tmp" "$DESKTOP_DST"; then
    rm -f "$tmp"
    return
  fi
  mv "$tmp" "$DESKTOP_DST"
  command -v update-desktop-database >/dev/null \
    && update-desktop-database "$(dirname "$DESKTOP_DST")" 2>/dev/null || true
  log "installed launcher override $DESKTOP_DST"
}

# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

cmd_render() {
  [[ -f "$THEME_JSON" ]] || die "$THEME_JSON not found"
  render_css
  render_darkreader
  install_desktop_override
  if ! is_running; then
    # Fresh machine: 05 may have seeded Preferences, but Local State only
    # exists once Vivaldi has run. The next update.sh (Vivaldi closed)
    # or a launch through this script applies the theme.
    if [[ -f "$PREFS" && -f "$LOCAL_STATE" ]]; then
      apply_prefs
    else
      log "Vivaldi has not run on this machine yet; theme applies on a later update.sh"
    fi
  elif [[ "${VIVALDI_RICE_RESTART:-0}" == 1 ]]; then
    restart_vivaldi
  else
    log "Vivaldi is running; theme applies on next launch"
    notify "Restart Vivaldi to apply $(rice_name)"
  fi
  if [[ -f "$MODS_DIR/darkreader.json" ]]; then
    log "Dark Reader: import $MODS_DIR/darkreader.json (Settings > Manage settings > Import; Ctrl+L in the file picker to paste the path)"
  fi
}

cmd_setup() {
  require_closed
  [[ -f "$MODS_DIR/rice.css.tpl" ]] || die "$MODS_DIR/rice.css.tpl missing (run update.sh, or scripts/05-dotfiles-copy.sh)"
  json_edit "$PREFS" '.vivaldi //= {} | .vivaldi.status_bar //= {} | .vivaldi.status_bar.display = "off"'
  cmd_render
  cat <<EOF

Setup done. One manual step remains (extensions keep their settings in
browser storage that no script can write):
  1. Install Dark Reader from the Chrome Web Store.
  2. Dark Reader > Settings > Manage settings > Import settings
     > $MODS_DIR/darkreader.json
     (.config is hidden: press Ctrl+L in the file picker and paste the path)
Repeat step 2 after switching rices.
EOF
}

cmd_launch() {
  if ! is_running && [[ -f "$PREFS" ]]; then
    apply_prefs >/dev/null 2>&1 || warn "could not apply rice theme, launching anyway"
  fi
  exec "$(vivaldi_bin)" "$@"
}

cmd_inspect() {
  is_running && die "quit Vivaldi first (UI devtools only work on a fresh start)"
  log "then open vivaldi://inspect/#apps and inspect window.html"
  exec "$(vivaldi_bin)" --debug-packed-apps --silent-debugger-extension-api
}

cmd_status() {
  printf 'rice:        %s\n' "$(rice_name)"
  printf 'running:     %s\n' "$(is_running && echo "yes (pid $(browser_pid))" || echo no)"
  printf 'css flag:    %s\n' "$(jq -r '.browser.enabled_labs_experiments // [] | index("vivaldi-css-mods@1") | if . then "on" else "off" end' "$LOCAL_STATE" 2>/dev/null || echo '?')"
  printf 'mods dir:    %s\n' "$(jq -r '.vivaldi.appearance.css_ui_mods_directory // "unset"' "$PREFS" 2>/dev/null || echo '?')"
  printf 'theme:       %s\n' "$(jq -r '.vivaldi.themes.current // "unset"' "$PREFS" 2>/dev/null || echo '?')"
  printf 'schedule:    %s\n' "$(jq -r '.vivaldi.theme.schedule.enabled // "system"' "$PREFS" 2>/dev/null || echo '?')"
  printf 'launcher:    %s\n' "$([[ -f "$DESKTOP_DST" ]] && grep -m1 '^Exec=' "$DESKTOP_DST" || echo 'not installed')"
  printf 'rice.css:    %s\n' "$([[ -s "$MODS_DIR/rice.css" ]] && echo ok || echo missing)"
}

case "${1:-}" in
  setup)   shift; cmd_setup "$@" ;;
  render)  shift; cmd_render "$@" ;;
  apply)   shift; apply_prefs "$@" ;;
  launch)  shift; cmd_launch "$@" ;;
  inspect) shift; cmd_inspect "$@" ;;
  status)  shift; cmd_status "$@" ;;
  *) sed -n '2,24p' "$SELF" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
