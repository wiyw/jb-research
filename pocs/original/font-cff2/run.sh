#!/usr/bin/env bash

set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$(mktemp -d "${TMPDIR:-/tmp}/jb-font-cff2.XXXXXX")"
trap 'rm -rf "$out"' EXIT

uv run --with fonttools python "$here/gen.py" "$out"

clang -O0 -g -o "$out/fontprobe" "$here/probe.c" \
  -framework CoreText -framework CoreGraphics -framework CoreFoundation

shopt -s nullglob
for font in "$out"/*.otf; do
  printf '%s\n' "--- $(basename "$font") ---"
  set +e
  "$out/fontprobe" "$font"
  rc=$?
  set -e
  printf 'exit=%s\n' "$rc"
done
