#!/usr/bin/env bash
# Export pseudocode for every extracted dylib with Zword.
#
# Output goes to 27.x/decompiled/*.tsv, which is local-only and gitignored.
# Expect several minutes per large library (CoreGraphics and ImageIO are ~10 MB).

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

LIST="$SCRIPTS_DIR/binaries.txt"
[ -f "$LIST" ] || die "missing binary list: $LIST"

resolve_zword

for version in 27.0.1 27.2; do
  src="$REPO_ROOT/$version/extracted_dylibs"
  out="$REPO_ROOT/$version/decompiled"

  if [ ! -d "$src" ]; then
    warn "no binaries for $version at $src; skipping (run scripts/extract-dylibs.sh)"
    continue
  fi

  mkdir -p "$out"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    bin="$src/$name"
    if [ ! -f "$bin" ]; then
      warn "missing $bin; skipping"
      continue
    fi
    base="${name%.dylib}"
    outfile="$out/$base.tsv"
    if [ -e "$outfile" ]; then
      warn "$outfile exists; skipping (remove it to export again)"
      continue
    fi
    log "Exporting $version/$name with Zword"
    "$SCRIPTS_DIR/zword-decompile.sh" "$bin" -o "$outfile"
  done <"$LIST"
done

log "Zword exports ready under 27.0.1/decompiled and 27.2/decompiled"
