#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
resolve_zword

usage() {
  cat <<'EOF'
Usage: zword-diff.sh <old> <new> [options]

Compare two builds of one binary with Zword. <old> and <new> may be paths or
64-digit binary IDs.

Options:
      --store DIR          Zword store (default: .zword at the repo root)
  -v, --view VIEW          summary, changed, identical, added, removed, unmatched
                           or pair (default: summary)
  -f, --function TARGET    Function for --view pair (name or 0x address)
      --pair TARGET        Shorthand for --view pair --function TARGET
      --changed            Shorthand for --view changed
      --added              Shorthand for --view added
      --removed            Shorthand for --view removed
      --side old|new       Build --function/--from/--to refer to
      --name-contains T    Keep rows whose name contains T
      --from ADDRESS       Keep rows at or above this address
      --to ADDRESS         Keep rows below this address
      --offset N           Row offset
      --limit N            Rows per page
      --detail LEVEL       brief or full
      --no-names           Match without symbol/export names
  -h, --help               Show this help

Examples:
  scripts/zword-diff.sh 27.0.1/extracted_dylibs/libxpc.dylib \
      27.2/extracted_dylibs/libxpc.dylib
  scripts/zword-diff.sh 27.0.1/extracted_dylibs/ImageIO \
      27.2/extracted_dylibs/ImageIO --changed --name-contains HDR
  scripts/zword-diff.sh 27.0.1/extracted_dylibs/ImageIO \
      27.2/extracted_dylibs/ImageIO --pair IIOGetHDRGainMap
EOF
}

OLD=""
NEW=""
STORE=""
VIEW="summary"
FUNCTION=""
SIDE=""
NAME_CONTAINS=""
FROM=""
TO=""
OFFSET=""
LIMIT=""
DETAIL=""
NO_NAMES=0

while [ $# -gt 0 ]; do
  case "$1" in
    --store)          STORE="${2:?missing value for $1}"; shift 2 ;;
    -v|--view)        VIEW="${2:?missing value for $1}"; shift 2 ;;
    -f|--function)    FUNCTION="${2:?missing value for $1}"; shift 2 ;;
    --pair)           VIEW="pair"; FUNCTION="${2:?missing value for $1}"; shift 2 ;;
    --changed)        VIEW="changed"; shift ;;
    --added)          VIEW="added"; shift ;;
    --removed)        VIEW="removed"; shift ;;
    --side)           SIDE="${2:?missing value for $1}"; shift 2 ;;
    --name-contains)  NAME_CONTAINS="${2:?missing value for $1}"; shift 2 ;;
    --from)           FROM="${2:?missing value for $1}"; shift 2 ;;
    --to)             TO="${2:?missing value for $1}"; shift 2 ;;
    --offset)         OFFSET="${2:?missing value for $1}"; shift 2 ;;
    --limit)          LIMIT="${2:?missing value for $1}"; shift 2 ;;
    --detail)         DETAIL="${2:?missing value for $1}"; shift 2 ;;
    --no-names)       NO_NAMES=1; shift ;;
    -h|--help)        usage; exit 0 ;;
    -*)               die "unknown option: $1" ;;
    *)
      if [ -z "$OLD" ]; then
        OLD="$1"
      elif [ -z "$NEW" ]; then
        NEW="$1"
      else
        die "unexpected argument: $1"
      fi
      shift
      ;;
  esac
done

[ -n "$OLD" ] && [ -n "$NEW" ] || { usage; exit 2; }

normalize_target() {
  if [ -e "$1" ]; then
    (cd "$(dirname "$1")" && printf '%s/%s\n' "$(pwd)" "$(basename "$1")")
  else
    printf '%s\n' "$1"
  fi
}

OLD="$(normalize_target "$OLD")"
NEW="$(normalize_target "$NEW")"

if [ -z "$STORE" ]; then
  STORE="$REPO_ROOT/.zword"
fi
mkdir -p "$STORE"
STORE="$(cd "$STORE" && pwd)"
chmod 700 "$STORE"

if [ -n "$FUNCTION" ] && [ "$VIEW" = "summary" ]; then
  VIEW="pair"
fi

args=(diff "$OLD" "$NEW" --store "$STORE" --view "$VIEW")
if [ -n "$FUNCTION" ]; then
  args+=(--function "$FUNCTION")
fi
if [ -n "$SIDE" ]; then
  args+=(--side "$SIDE")
fi
if [ -n "$NAME_CONTAINS" ]; then
  args+=(--name-contains "$NAME_CONTAINS")
fi
if [ -n "$FROM" ]; then
  args+=(--from "$FROM")
fi
if [ -n "$TO" ]; then
  args+=(--to "$TO")
fi
if [ -n "$OFFSET" ]; then
  args+=(--offset "$OFFSET")
fi
if [ -n "$LIMIT" ]; then
  args+=(--limit "$LIMIT")
fi
if [ -n "$DETAIL" ]; then
  args+=(--detail "$DETAIL")
fi
if [ "$NO_NAMES" -eq 1 ]; then
  args+=(--no-names)
fi

exec "$ZWORD" "${args[@]}"
