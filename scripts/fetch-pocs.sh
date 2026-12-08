#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

if [ -f "$REPO_ROOT/versions.env" ]; then
  . "$REPO_ROOT/versions.env"
fi
CINDER27_URL="${CINDER27_URL:-https://git.jbjflab.top/admin/cinder27.git}"
CINDER27_COMMIT="${CINDER27_COMMIT:-}"
POCS_ROOT="${POCS_ROOT:-$REPO_ROOT/pocs}"
SRC="${CINDER27_SRC:-$POCS_ROOT/.cinder27-src}"

need git
mkdir -p "$POCS_ROOT"

if [ -d "$SRC/.git" ]; then
  git -C "$SRC" remote set-url origin "$CINDER27_URL"
  git -C "$SRC" fetch --tags --prune origin
else
  git clone "$CINDER27_URL" "$SRC"
fi

if [ -n "$CINDER27_COMMIT" ]; then
  git -C "$SRC" checkout --detach "$CINDER27_COMMIT"
else
  branch="$(git -C "$SRC" symbolic-ref --quiet --short HEAD 2>/dev/null || echo main)"
  git -C "$SRC" checkout "$branch"
  git -C "$SRC" pull --ff-only
fi

copy_dir() {
  src="$SRC/$1"
  dest="$POCS_ROOT/$2"
  if [ ! -d "$src" ]; then
    warn "upstream has no $1; skipping"
    return 0
  fi
  mkdir -p "$dest"
  if command -v rsync >/dev/null 2>&1; then
    rsync -a --delete "$src/" "$dest/"
  else
    cp -R "$src/." "$dest/"
  fi
}

copy_file() {
  src="$SRC/$1"
  dest="$POCS_ROOT/$2"
  if [ ! -f "$src" ]; then
    warn "upstream has no $1; skipping"
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  cp -f "$src" "$dest"
}

for src in "$SRC"/CVE-*/; do
  [ -d "$src" ] || continue
  name="$(basename "$src")"
  dest="$POCS_ROOT/cves/$name"
  mkdir -p "$dest"
  if command -v rsync >/dev/null 2>&1; then
    rsync -a --delete "$src/" "$dest/"
  else
    cp -R "$src/." "$dest/"
  fi
done

for src in "$SRC"/*/; do
  name="$(basename "$src")"
  case "$name" in
    CVE-*|.git|Sources|scripts|Resources|docs|tools|automation|logs|writeups|build|dist|seeds)
      continue
      ;;
  esac
  copy_dir "$name" "$name"
done

copy_dir Sources Sources
copy_dir scripts scripts
copy_dir Resources Resources
copy_dir docs docs
copy_dir tools tools
copy_file Info.plist Info.plist
copy_file README.md CINDER27-README.md

log "Cinder27 sources restored under $POCS_ROOT (gitignored paths)"
