#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

usage() {
  cat <<'EOF'
Usage: zword-decompile.sh <binary|ipsw|dyld-cache> [options]

Targets:
  an extracted dylib, a dyld shared cache (requires --image), or an IPSW
  (the dyld cache is extracted with ipsw first; --image is then required)

Actions (default: whole-binary sweep-export):
  -f, --function TARGET   Decompile one function (name or address); repeatable
  -l, --list              List discovered functions
      --find-function N   Find functions/imports by name
      --find-string TEXT  Find strings and their referencing functions
      --callers TARGET    List callers of a function
      --caller-args TARGET
                          Show what callers pass as an argument (needs --arg N)
      --arg N             Argument number for --caller-args (1..32)
      --metadata          Dump ObjC/Swift metadata summary
      --metadata-kind K   Metadata kind (classes, selectors, swift_types, ...)

Options:
  -o, --output FILE       Output for -f (text) or whole-binary export
                          (TSV, or C-like text when FILE ends in .c)
      --store DIR         Zword store (default: 27.x/.zword beside the target)
      --image IMAGE       dyld shared cache image (index, install name or name)
      --kext KEXT         kernelcache kext bundle id
      --workers N         Whole-binary sweep workers
      --limit N           Row limit for list/find actions
      --detail LEVEL      brief or full
      --contains          Substring match for --find-function
      --named-only        --list: only named functions
  -h, --help              Show this help

Examples:
  scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap
  scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -o 27.2/decompiled/ImageIO.tsv
  scripts/zword-decompile.sh 27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
      --image ImageIO -f IIOGetHDRGainMap
  scripts/zword-decompile.sh 27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw \
      --image ImageIO -l
EOF
}

BIN=""
OUT=""
LIST_ONLY=0
FIND_NAME=""
FIND_STRING=""
CALLERS=""
CALLER_ARGS=""
ARG_N=""
METADATA=0
METADATA_KIND=""
IMAGE=""
KEXT=""
STORE=""
WORKERS=""
LIMIT=""
DETAIL=""
CONTAINS=0
NAMED_ONLY=0
declare -a TARGETS=()

while [ $# -gt 0 ]; do
  case "$1" in
    -o|--output)        OUT="${2:?missing value for $1}"; shift 2 ;;
    -f|--function)      TARGETS+=("${2:?missing value for $1}"); shift 2 ;;
    -l|--list)          LIST_ONLY=1; shift ;;
    --find-function|--find) FIND_NAME="${2:?missing value for $1}"; shift 2 ;;
    --find-string|--string) FIND_STRING="${2:?missing value for $1}"; shift 2 ;;
    --callers)          CALLERS="${2:?missing value for $1}"; shift 2 ;;
    --caller-args)      CALLER_ARGS="${2:?missing value for $1}"; shift 2 ;;
    --arg)              ARG_N="${2:?missing value for $1}"; shift 2 ;;
    --metadata)         METADATA=1; shift ;;
    --metadata-kind)    METADATA_KIND="${2:?missing value for $1}"; METADATA=1; shift 2 ;;
    --image)            IMAGE="${2:?missing value for $1}"; shift 2 ;;
    --kext)             KEXT="${2:?missing value for $1}"; shift 2 ;;
    --store)            STORE="${2:?missing value for $1}"; shift 2 ;;
    --workers)          WORKERS="${2:?missing value for $1}"; shift 2 ;;
    --limit)            LIMIT="${2:?missing value for $1}"; shift 2 ;;
    --detail)           DETAIL="${2:?missing value for $1}"; shift 2 ;;
    --contains)         CONTAINS=1; shift ;;
    --named-only)       NAMED_ONLY=1; shift ;;
    -h|--help)          usage; exit 0 ;;
    -*)                 die "unknown option: $1" ;;
    *)                  [ -z "$BIN" ] || die "unexpected argument: $1"; BIN="$1"; shift ;;
  esac
done

[ -n "$BIN" ] || { usage; exit 2; }
[ -e "$BIN" ] || die "no such target: $BIN"
BIN="$(cd "$(dirname "$BIN")" && pwd)/$(basename "$BIN")"

if [ -n "$ARG_N" ] && [ -z "$CALLER_ARGS" ]; then
  die "--arg requires --caller-args"
fi

resolve_zword

version_dir_for() {
  case "$1" in
    "$REPO_ROOT"/27.0.1/*) printf '%s\n' "$REPO_ROOT/27.0.1" ;;
    "$REPO_ROOT"/27.2/*)   printf '%s\n' "$REPO_ROOT/27.2" ;;
    *)                     return 0 ;;
  esac
}

VERSION_DIR="$(version_dir_for "$BIN")"
if [ -z "$STORE" ]; then
  if [ -n "$VERSION_DIR" ]; then
    STORE="$VERSION_DIR/.zword"
  else
    STORE="$REPO_ROOT/.zword"
  fi
fi
mkdir -p "$STORE"
STORE="$(cd "$STORE" && pwd)"
chmod 700 "$STORE"

if [[ "$BIN" == *.ipsw ]]; then
  command -v ipsw >/dev/null 2>&1 || die "ipsw not found; install with 'brew install ipsw'"
  [ -n "$VERSION_DIR" ] || die "an IPSW target must live under 27.0.1/ or 27.2/"
  [ -n "$IMAGE" ] || die "an IPSW target requires --image (for example --image ImageIO)"
  log "Extracting the dyld shared cache from $BIN"
  ipsw extract --dyld --dyld-arch arm64e -o "$VERSION_DIR/data" "$BIN" >/dev/null
  CACHE=""
  for candidate in "$VERSION_DIR"/data/*__iPhone17,3/dyld_shared_cache_arm64e; do
    if [ -f "$candidate" ]; then
      CACHE="$candidate"
      break
    fi
  done
  [ -n "$CACHE" ] || die "no dyld_shared_cache_arm64e found under $VERSION_DIR/data"
  BIN="$CACHE"
fi

is_dyld_cache() {
  [[ "$(basename "$1")" == dyld_shared_cache_* ]]
}

if is_dyld_cache "$BIN"; then
  [ -n "$IMAGE" ] || die "a dyld shared cache target requires --image (for example --image ImageIO)"
elif [ -n "$IMAGE" ]; then
  die "--image is only valid for a dyld shared cache target"
fi

run_json() {
  if [ -n "$OUT" ]; then
    "$@" >"$OUT"
    log "Wrote $OUT"
  else
    "$@"
  fi
}

if [ "$LIST_ONLY" -eq 1 ] && is_dyld_cache "$BIN"; then
  args=(dyld-cache "$BIN" symbols --image "$IMAGE" --store "$STORE")
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

TARGET="$BIN"
IMAGE_LABEL=""
if [ -n "$IMAGE" ]; then
  need jq
  IMAGE_LABEL="$(printf '%s' "$IMAGE" | tr '/ ' '__')"
  selection="$("$ZWORD" dyld-cache "$BIN" select --image "$IMAGE" --store "$STORE")"
  TARGET="$(printf '%s\n' "$selection" | jq -r '.binary_id // empty')"
  [ -n "$TARGET" ] || die "could not select image '$IMAGE' from $BIN"
  image_name="$(printf '%s\n' "$selection" | jq -r '.install_name // empty')"
  image_index="$(printf '%s\n' "$selection" | jq -r '.image_index // empty')"
  log "Selected ${image_name:-$IMAGE}${image_index:+ (image $image_index)}"
fi

if [ "${#TARGETS[@]}" -gt 0 ]; then
  if [ -n "$OUT" ]; then
    : >"$OUT"
  fi
  count=0
  for fn in "${TARGETS[@]}"; do
    args=(decompile "$TARGET" "$fn" --text --store "$STORE")
    if [ -n "$DETAIL" ]; then
      args+=(--detail "$DETAIL")
    fi
    if [ -n "$KEXT" ]; then
      args+=(--kext "$KEXT")
    fi
    if [ -n "$OUT" ]; then
      {
        printf '// %s\n' "$fn"
        "$ZWORD" "${args[@]}"
        printf '\n'
      } >>"$OUT"
    else
      "$ZWORD" "${args[@]}"
    fi
    count=$((count + 1))
  done
  if [ -n "$OUT" ]; then
    log "Wrote $count function(s) to $OUT"
  fi
  exit 0
fi

if [ "$LIST_ONLY" -eq 1 ]; then
  args=(preview-function-inventory "$TARGET" --store "$STORE")
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  if [ "$NAMED_ONLY" -eq 1 ]; then
    args+=(--named-only)
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

if [ -n "$FIND_NAME" ]; then
  args=(find-function "$TARGET" "$FIND_NAME" --store "$STORE")
  if [ "$CONTAINS" -eq 1 ]; then
    args+=(--contains)
  fi
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  if [ -n "$DETAIL" ]; then
    args+=(--detail "$DETAIL")
  fi
  if [ -n "$KEXT" ]; then
    args+=(--kext "$KEXT")
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

if [ -n "$FIND_STRING" ]; then
  args=(find-string "$TARGET" "$FIND_STRING" --store "$STORE")
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  if [ -n "$DETAIL" ]; then
    args+=(--detail "$DETAIL")
  fi
  if [ -n "$KEXT" ]; then
    args+=(--kext "$KEXT")
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

if [ -n "$CALLERS" ]; then
  args=(callers "$TARGET" "$CALLERS" --store "$STORE")
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  if [ -n "$DETAIL" ]; then
    args+=(--detail "$DETAIL")
  fi
  if [ -n "$KEXT" ]; then
    args+=(--kext "$KEXT")
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

if [ -n "$CALLER_ARGS" ]; then
  args=(caller-args "$TARGET" "$CALLER_ARGS" --arg "$ARG_N" --store "$STORE")
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  if [ -n "$DETAIL" ]; then
    args+=(--detail "$DETAIL")
  fi
  if [ -n "$KEXT" ]; then
    args+=(--kext "$KEXT")
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

if [ "$METADATA" -eq 1 ]; then
  args=(metadata "$TARGET" --store "$STORE")
  if [ -n "$METADATA_KIND" ]; then
    args+=(--kind "$METADATA_KIND")
  fi
  if [ -n "$LIMIT" ]; then
    args+=(--limit "$LIMIT")
  fi
  if [ -n "$DETAIL" ]; then
    args+=(--detail "$DETAIL")
  fi
  if [ -n "$KEXT" ]; then
    args+=(--kext "$KEXT")
  fi
  run_json "$ZWORD" "${args[@]}"
  exit 0
fi

if [ -z "$OUT" ]; then
  if [ -n "$VERSION_DIR" ]; then
    OUT="$VERSION_DIR/decompiled/$(basename "$BIN")"
    if [ -n "$IMAGE_LABEL" ]; then
      OUT="$OUT.$IMAGE_LABEL"
    fi
    OUT="$OUT.tsv"
  else
    OUT="$BIN.tsv"
  fi
fi
[ ! -e "$OUT" ] || die "refusing to overwrite existing export: $OUT"
mkdir -p "$(dirname "$OUT")"
export_tsv="$OUT"
clean_c=0
if [[ "$OUT" == *.c ]]; then
  clean_c=1
  export_tsv="$(dirname "$OUT")/.zword-export.$$.tsv"
  rm -f "$export_tsv"
  trap 'rm -f "$export_tsv"' EXIT
fi
args=(sweep-export "$TARGET" --output "$export_tsv" --store "$STORE")
if [ -n "$WORKERS" ]; then
  args+=(--workers "$WORKERS")
fi
"$ZWORD" "${args[@]}"
if [ "$clean_c" -eq 1 ]; then
  python3 "$SCRIPTS_DIR/zword-tsv-to-c.py" "$export_tsv" "$OUT" "$(basename "$BIN")"
  log "Wrote Zword pseudocode C to $OUT"
else
  log "Wrote Zword pseudocode TSV to $OUT"
fi
