#!/usr/bin/env bash
# Regenerate the 27.0.1 -> 27.2 diff reports with `ipsw diff`.
#
# The analysis/ tree is derived from Apple firmware and is local-only; it is
# excluded from git and must be regenerated on each machine.

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

need ipsw

OLD="$REPO_ROOT/27.0.1/data/iPhone17,3_27.0.1_24A446_Restore.ipsw"
NEW="$REPO_ROOT/27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw"
OUT="$REPO_ROOT/analysis/27_0_1_24A446_vs_27_2_24B119"

[ -f "$OLD" ] || die "missing $OLD; run scripts/fetch-firmware.sh first"
[ -f "$NEW" ] || die "missing $NEW; run scripts/fetch-firmware.sh first"

mkdir -p "$(dirname "$OUT")"
log "Generating diff report at ${OUT#"$REPO_ROOT/"}"
ipsw diff "$OLD" "$NEW" --output "$OUT" --markdown --fw

log "Diff report ready at analysis/27_0_1_24A446_vs_27_2_24B119"
