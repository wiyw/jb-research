#!/usr/bin/env bash
# Shared helpers for the jb-research scripts.
#
# Source this from a script with:
#   source "$(dirname "$0")/lib/common.sh"

set -euo pipefail

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$(cd "$LIB_DIR/.." && pwd)"
REPO_ROOT="$(cd "$SCRIPTS_DIR/.." && pwd)"
export LIB_DIR SCRIPTS_DIR REPO_ROOT

CUTTER_APP_DEFAULT="/Applications/Cutter.app"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*" >&2; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

need() { command -v "$1" >/dev/null 2>&1 || die "missing '$1' (see docs/firmware.md)"; }

resolve_zword() {
  if [ -n "${ZWORD:-}" ] && [ -x "${ZWORD}" ]; then
    export ZWORD
    return 0
  fi
  if command -v zword >/dev/null 2>&1; then
    ZWORD="$(command -v zword)"
    export ZWORD
    return 0
  fi
  die "zword not found. Install it from https://github.com/sai2fast/zword (cargo install --locked --git https://github.com/sai2fast/zword --bin zword --bin zword-mcp) or set ZWORD=/path/to/zword."
}

# Absolute path to an installed Cutter.app, if any.
find_cutter_app() {
  if [ -n "${CUTTER_APP:-}" ] && [ -d "$CUTTER_APP" ]; then
    printf '%s\n' "$CUTTER_APP"
    return 0
  fi
  if [ -d "$CUTTER_APP_DEFAULT" ]; then
    printf '%s\n' "$CUTTER_APP_DEFAULT"
    return 0
  fi
  local found
  found="$(/usr/bin/mdfind 'kMDItemCFBundleIdentifier == "org.rizin.Cutter"' 2>/dev/null | head -n1 || true)"
  if [ -n "$found" ] && [ -d "$found" ]; then
    printf '%s\n' "$found"
  fi
}

# Resolve a usable rizin and its plugin/decompiler directories.
#
# Preference order:
#   1. $RIZIN, if it points at an executable
#   2. rizin on PATH (Homebrew or a manual install)
#   3. the rizin bundled inside Cutter.app
#
# Cutter ships rz-ghidra (the Ghidra decompiler). Its rizin binary is hardened
# and resolves `$ORIGIN/../lib`, which dyld refuses outside the bundle, so when
# we fall back to it we cache a re-signed copy with an absolute rpath.
resolve_rizin() {
  if [ -n "${RIZIN:-}" ] && [ -x "${RIZIN}" ]; then
    RIZIN_PLUGINS="${RZ_LIB_PLUGINS:-${RIZIN_PLUGINS:-}}"
    GHIDRA_SLEIGH="${GHIDRA_SLEIGH:-}"
    export RIZIN RIZIN_PLUGINS GHIDRA_SLEIGH
    [ -n "$RIZIN_PLUGINS" ] && export RZ_LIB_PLUGINS="$RIZIN_PLUGINS"
    return 0
  fi

  if command -v rizin >/dev/null 2>&1; then
    RIZIN="$(command -v rizin)"
    RIZIN_PLUGINS="${RZ_LIB_PLUGINS:-${RIZIN_PLUGINS:-}}"
    GHIDRA_SLEIGH="${GHIDRA_SLEIGH:-}"
    export RIZIN RIZIN_PLUGINS GHIDRA_SLEIGH
    [ -n "$RIZIN_PLUGINS" ] && export RZ_LIB_PLUGINS="$RIZIN_PLUGINS"
    return 0
  fi

  local app res cache
  app="$(find_cutter_app)"
  [ -n "$app" ] || die "rizin not found. Install Cutter (https://cutter.re) or rizin, or set RIZIN=/path/to/rizin."
  res="$app/Contents/Resources"
  [ -x "$res/bin/rizin" ] || die "Cutter found at '$app' but '$res/bin/rizin' is missing."

  cache="${XDG_CACHE_HOME:-$HOME/.cache}/jb-research/cutter-rizin"
  mkdir -p "$cache"
  RIZIN="$cache/rizin"

  if [ ! -x "$RIZIN" ] || [ "$res/lib" -nt "$RIZIN" ]; then
    log "Preparing a runnable copy of Cutter's bundled rizin"
    cp "$res/bin/rizin" "$RIZIN"
    chmod u+w "$RIZIN"
    install_name_tool -delete_rpath "\$ORIGIN/../lib" "$RIZIN" 2>/dev/null || true
    install_name_tool -add_rpath "$res/lib" "$RIZIN" 2>/dev/null
    codesign --force --sign - "$RIZIN" >/dev/null 2>&1 \
      || warn "ad-hoc codesign failed; the rizin copy may not launch"
  fi

  RIZIN_PLUGINS="$res/lib/rizin/plugins"
  GHIDRA_SLEIGH="$res/lib/rizin/plugins/rz_ghidra_sleigh"
  export RIZIN RIZIN_PLUGINS GHIDRA_SLEIGH RZ_LIB_PLUGINS="$RIZIN_PLUGINS"
}

# Build an rizin script that sets up the decompiler environment.
rizin_setup_commands() {
  printf 'e scr.color=0\n'
  printf 'e scr.utf8=false\n'
  if [ -n "${GHIDRA_SLEIGH:-}" ]; then
    printf 'e ghidra.sleighhome=%s\n' "$GHIDRA_SLEIGH"
  fi
}
