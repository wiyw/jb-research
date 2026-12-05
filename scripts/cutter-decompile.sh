#!/usr/bin/env bash
# Headless C decompilation with Cutter's bundled rizin + rz-ghidra.
#
# The decompiler is the same Ghidra decompiler Cutter shows in its GUI, so the
# output is comparable to a Cutter decompiler-pane export.

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: cutter-decompile.sh <binary> [options]

Decompile a Mach-O/ELF binary to C using rizin + rz-ghidra (the decompiler
bundled with Cutter).

Options:
  -o, --output FILE       Write to FILE (default: <binary>.c)
  -f, --function TARGET   Decompile one function (name or address); repeatable
  -l, --list              List analyzed functions and exit
  -h, --help              Show this help

Examples:
  scripts/cutter-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
      -o 27.2/decompiled/CoreGraphics.c
  scripts/cutter-decompile.sh 27.2/extracted_dylibs/libxpc.dylib \
      -f sym._xpc_retain
EOF
}

BIN=""
OUT=""
LIST_ONLY=0
declare -a TARGETS=()

while [ $# -gt 0 ]; do
  case "$1" in
    -o|--output)   OUT="${2:?missing value for $1}"; shift 2 ;;
    -f|--function) TARGETS+=("${2:?missing value for $1}"); shift 2 ;;
    -l|--list)     LIST_ONLY=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    -*)            die "unknown option: $1" ;;
    *)             [ -z "$BIN" ] || die "unexpected argument: $1"; BIN="$1"; shift ;;
  esac
done

[ -n "$BIN" ] || { usage; exit 2; }
[ -f "$BIN" ] || die "no such binary: $BIN"

resolve_rizin
[ -n "${GHIDRA_SLEIGH:-}" ] || warn "GHIDRA_SLEIGH is unset; if 'pdg' fails, set it to Cutter's rz_ghidra_sleigh directory"

if [ "$LIST_ONLY" -eq 1 ]; then
  "$RIZIN" -A -q -e scr.color=0 -e scr.utf8=false -c 'afl' "$BIN"
  exit 0
fi

# Single-function mode.
if [ "${#TARGETS[@]}" -gt 0 ]; then
  script="$(mktemp "${TMPDIR:-/tmp}/jb-research-rz.XXXXXX")"
  trap 'rm -f "$script"' EXIT
  {
    rizin_setup_commands
    for target in "${TARGETS[@]}"; do
      printf 's %s\n' "$target"
      printf 'pdg\n'
    done
  } >"$script"

  if [ -n "$OUT" ]; then
    "$RIZIN" -A -q -i "$script" "$BIN" >"$OUT"
    log "Wrote ${#TARGETS[@]} function(s) to $OUT"
  else
    "$RIZIN" -A -q -i "$script" "$BIN"
  fi
  exit 0
fi

# Whole-program mode. `pdg @@F` runs the decompiler over every analyzed
# function in a single rizin session, so analysis happens once.
[ -n "$OUT" ] || OUT="${BIN}.c"
mkdir -p "$(dirname "$OUT")"
rz_args=(-A -q -e scr.color=0 -e scr.utf8=false)
if [ -n "${GHIDRA_SLEIGH:-}" ]; then
  rz_args+=(-e "ghidra.sleighhome=$GHIDRA_SLEIGH")
fi
rz_args+=(-c 'pdg @@F')
"$RIZIN" "${rz_args[@]}" "$BIN" 2>/dev/null >"$OUT"
log "Wrote $(wc -l <"$OUT" | tr -d ' ') lines to $OUT"
