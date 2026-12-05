#!/usr/bin/env bash
# Decompile every extracted dylib to C with Cutter's rizin + rz-ghidra.
#
# Output goes to 27.x/decompiled/, which is local-only and gitignored. Expect
# several minutes per large library (CoreGraphics and ImageIO are ~10 MB).

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

LIST="$SCRIPTS_DIR/binaries.txt"
[ -f "$LIST" ] || die "missing binary list: $LIST"

resolve_rizin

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
    log "Decompiling $version/$name"
    "$SCRIPTS_DIR/cutter-decompile.sh" "$bin" -o "$out/$base.c"
  done <"$LIST"
done

log "Decompiled C ready under 27.0.1/decompiled and 27.2/decompiled"
