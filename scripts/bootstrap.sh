#!/usr/bin/env bash
# One-shot local setup for a fresh clone or another machine.
#
# Downloads the pinned IPSWs, extracts the dyld shared caches and the dylib
# set, regenerates the version diff, and optionally exports pseudocode for
# everything with Zword. Every generated artifact is local-only and gitignored.
# Cutter is optional and used only for visual GUI inspection.
#
# Usage:
#   scripts/bootstrap.sh                 # fetch + extract + diff
#   scripts/bootstrap.sh --decompile     # also export every dylib with Zword
#   scripts/bootstrap.sh --no-analysis   # skip the diff report
#   scripts/bootstrap.sh --no-firmware   # use existing data/ trees
#   scripts/bootstrap.sh --decompile --no-analysis

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

DO_DECOMPILE=0
DO_FIRMWARE=1
DO_ANALYSIS=1

for arg in "$@"; do
  case "$arg" in
    --decompile)   DO_DECOMPILE=1 ;;
    --no-firmware) DO_FIRMWARE=0 ;;
    --no-analysis) DO_ANALYSIS=0 ;;
    -h|--help)
      sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

if [ "$DO_FIRMWARE" -eq 1 ]; then
  "$SCRIPTS_DIR/fetch-firmware.sh"
  "$SCRIPTS_DIR/extract-dylibs.sh"
fi

if [ "$DO_ANALYSIS" -eq 1 ]; then
  "$SCRIPTS_DIR/regenerate-analysis.sh"
fi

if [ "$DO_DECOMPILE" -eq 1 ]; then
  resolve_zword
  log "Using zword: $ZWORD"
  "$SCRIPTS_DIR/decompile-all.sh"
fi

log "Bootstrap complete"
log "  Local dylibs:      27.0.1/extracted_dylibs, 27.2/extracted_dylibs"
log "  Local Zword exports: 27.0.1/decompiled, 27.2/decompiled (with --decompile)"
log "  Local diff report: analysis/27_0_1_24A446_vs_27_2_24B119"
