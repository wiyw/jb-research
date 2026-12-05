#!/usr/bin/env bash
# Pull the tracked dylib set out of each extracted dyld shared cache.
#
# The resulting 27.x/extracted_dylibs/ trees are local-only; .gitignore excludes
# them because they are Apple binaries and are not redistributed.

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

need ipsw

VERSIONS=("27.0.1:24A446" "27.2:24B119")
DEVICE="iPhone17,3"
LIST="$SCRIPTS_DIR/binaries.txt"

[ -f "$LIST" ] || die "missing binary list: $LIST"

for pair in "${VERSIONS[@]}"; do
  version="${pair%%:*}"
  build="${pair##*:}"
  cache="$REPO_ROOT/$version/data/${build}__${DEVICE}/dyld_shared_cache_arm64e"
  out="$REPO_ROOT/$version/extracted_dylibs"

  [ -f "$cache" ] || die "shared cache missing for $version; run scripts/fetch-firmware.sh first"
  mkdir -p "$out"

  while IFS= read -r name; do
    [ -n "$name" ] || continue
    log "Extracting $version/$name"
    ( cd "$REPO_ROOT" && ipsw dyld extract "$version/data/${build}__${DEVICE}/dyld_shared_cache_arm64e" \
        "$name" -o "$version/extracted_dylibs" )
  done <"$LIST"
done

log "Dylibs ready under 27.0.1/extracted_dylibs and 27.2/extracted_dylibs"
