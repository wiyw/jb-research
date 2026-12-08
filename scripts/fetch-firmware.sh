#!/usr/bin/env bash
# Download the two pinned restore images and extract their dyld shared caches.
#
# Nothing here is tracked in git. Output lands in the per-version data/ trees,
# which .gitignore excludes.

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

need ipsw

# version:build pairs used for the local firmware work trees
VERSIONS=("27.0.1:24A446" "27.2:24B119")
DEVICE="iPhone17,3"

for pair in "${VERSIONS[@]}"; do
  version="${pair%%:*}"
  build="${pair##*:}"
  ipsw_name="${DEVICE}_${version}_${build}_Restore.ipsw"
  data_dir="$REPO_ROOT/$version/data"
  ipsw_path="$data_dir/$ipsw_name"

  mkdir -p "$data_dir"

  if [ -f "$ipsw_path" ]; then
    log "IPSW already present: $version/$ipsw_name"
  else
    log "Downloading iOS $version ($build) to $version/data"
    ( cd "$REPO_ROOT" && ipsw download ipsw --device "$DEVICE" --build "$build" \
        --confirm --output "$version/data" )
  fi

  checksum_file="$REPO_ROOT/$version/checksums.txt.sha1"
  if [ -f "$checksum_file" ]; then
    log "Verifying $version checksum"
    ( cd "$data_dir" && shasum -a 1 -c "$checksum_file" )
  else
    warn "No local checksum file for $version; skipping SHA-1 verification"
  fi

  cache="$data_dir/${build}__${DEVICE}/dyld_shared_cache_arm64e"
  if [ -f "$cache" ]; then
    log "Shared cache already extracted: $version"
  else
    log "Extracting arm64e dyld shared cache for $version"
    ( cd "$REPO_ROOT" && ipsw extract --dyld --dyld-arch arm64e \
        --output "$version/data" "$version/data/$ipsw_name" )
  fi
done

log "Firmware ready under 27.0.1/data and 27.2/data"
