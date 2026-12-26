#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

if [ -f "$REPO_ROOT/versions.env" ]; then
  . "$REPO_ROOT/versions.env"
fi
CINDER27_URL="${CINDER27_URL:-https://git.jbjflab.top/admin/cinder27.git}"
CINDER27_COMMIT="${CINDER27_COMMIT:-}"
POCS_ROOT="${POCS_ROOT:-$REPO_ROOT/pocs}"
EXTERNAL="$POCS_ROOT/external"

need git
mkdir -p "$EXTERNAL"

REPOS=(
  "cinder27|$CINDER27_URL|$CINDER27_COMMIT"
  "kimi-iosurface-uaf|https://github.com/Kimi-2011/ios27-iosurface-uaf|"
  "rust505-112477|https://github.com/Rust505/CVE-2026-112477|"
  "israce-probe|https://github.com/sparticle62ops/israce-probe|"
  "tims-cooked|https://github.com/ramonburf/Tims-Cooked|"
  "skvlent-ios27|https://github.com/SKVLENT/iOS27-Research-Exploits|"
  "mac-xk-kernel-primitives|https://github.com/Mac-XK/iOS27-Kernel-Primitives|"
  "7331-27-soon-tm|https://github.com/7331/27-soon-tm|"
  "arch-patch-analysis|https://github.com/Arch087146/iOS-27.0.1-27.2-jailbreak-patch-analysis|"
  "sptm-research|https://github.com/IvanIVGrozny/iOS27.0.1-SPTM-Research|"
  "liter8|https://github.com/Xplo8E/Liter8|"
  "machokit|https://github.com/p-x9/MachOKit|"
  "worse-query|https://github.com/forcequitOS/worse_query|"
  "airlift|https://github.com/0xjohnnydev/airlift|"
  "27write|https://github.com/jaycetheog081-ux/27write|"
  "azozz-ios-research|https://github.com/AzozzALFiras/iOS-Research|"
  "hotd0g|https://github.com/lostfnm/hotd0g|"
)

for entry in "${REPOS[@]}"; do
  IFS='|' read -r name url pin <<<"$entry"
  dest="$EXTERNAL/$name"
  if [ -d "$dest/.git" ]; then
    git -C "$dest" remote set-url origin "$url"
    git -C "$dest" fetch --tags --prune origin
  else
    if [ -e "$dest" ]; then
      die "$dest exists but is not a git checkout"
    fi
    git clone "$url" "$dest"
  fi

  if [ -n "$pin" ]; then
    git -C "$dest" checkout --detach "$pin"
  else
    git -C "$dest" remote set-head origin --auto >/dev/null 2>&1 || true
    branch="$(git -C "$dest" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
    branch="${branch#origin/}"
    if [ -z "$branch" ]; then
      branch="$(git -C "$dest" symbolic-ref --quiet --short HEAD 2>/dev/null || echo main)"
    fi
    git -C "$dest" checkout "$branch"
    git -C "$dest" pull --ff-only origin "$branch"
  fi
  log "Fetched $name into $dest"
done

log "External PoC repositories are under $EXTERNAL"
