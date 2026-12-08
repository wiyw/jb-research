#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
cd "$REPO_ROOT"

python3 scripts/mermaid-sync.py

shopt -s nullglob
mmds=(docs/diagrams/*.mmd)
needs_render=0
if [ -n "$(git status --porcelain -- docs/diagrams)" ]; then
  needs_render=1
fi
for mmd in "${mmds[@]}"; do
  base="${mmd%.mmd}"
  if [ ! -f "$base.svg" ] || [ ! -f "$base-dark.svg" ]; then
    needs_render=1
  fi
done

if [ "$needs_render" -eq 0 ]; then
  log "Mermaid sources unchanged; skipping rendering"
  exit 0
fi

if command -v mmdc >/dev/null 2>&1; then
  mmdc_cmd=(mmdc)
elif command -v npx >/dev/null 2>&1; then
  mmdc_cmd=(npx -y @mermaid-js/mermaid-cli)
else
  die "mmdc or npx is required to render Mermaid diagrams"
fi

puppeteer="$(mktemp "${TMPDIR:-/tmp}/jb-mermaid-puppeteer.XXXXXX.json")"
trap 'rm -f "$puppeteer"' EXIT
printf '%s\n' '{"args":["--no-sandbox","--disable-setuid-sandbox"]}' >"$puppeteer"

for mmd in "${mmds[@]}"; do
  base="${mmd%.mmd}"
  log "Rendering $mmd"
  "${mmdc_cmd[@]}" -i "$mmd" -o "$base.svg" -t default -b transparent -p "$puppeteer"
  "${mmdc_cmd[@]}" -i "$mmd" -o "$base-dark.svg" -t dark -b transparent -p "$puppeteer"
done
