#!/usr/bin/env bash
# Open a binary in the Cutter GUI, optionally after extracting it.
#
# Usage: scripts/open-cutter.sh <binary>

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

[ $# -eq 1 ] || { printf 'Usage: %s <binary>\n' "$(basename "$0")" >&2; exit 2; }
BIN="$1"
[ -f "$BIN" ] || die "no such binary: $BIN"

app="$(find_cutter_app)"
if [ -z "$app" ]; then
  die "Cutter.app not found. Install Cutter from https://cutter.re or set CUTTER_APP=/path/to/Cutter.app."
fi

log "Opening $BIN in Cutter"
open -a "$app" --args "$(cd "$(dirname "$BIN")" && pwd)/$(basename "$BIN")"
