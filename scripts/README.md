# Scripts

These scripts reconstruct every local artifact from the pinned firmware. None
of the generated output is committed: the IPSWs, extracted dylibs, decompiled
exports, and diff reports are all gitignored because they contain Apple
binaries or derived code.

## Requirements

- macOS on Apple Silicon (the tracked dylibs are `arm64e`)
- [`ipsw`](https://blacktop.github.io/ipsw): `brew install ipsw`
- [Zword](https://github.com/sai2fast/zword), the primary headless decompiler
  (Rust 1.98+):
  ```sh
  cargo install --locked --git https://github.com/sai2fast/zword \
    --bin zword --bin zword-mcp
  zword-mcp setup
  ```
- `jq`, `python3`, and `git` for automation
- Optional: [Cutter](https://cutter.re) for visual GUI inspection only:
  `brew install --cask cutter`

## One-shot setup

```sh
scripts/setup.sh                 # full prep: tools, firmware, PoCs, dylibs
scripts/bootstrap.sh              # firmware only (download + verify + extract + diff)
scripts/bootstrap.sh --decompile  # also export every dylib with Zword
```

## Individual steps

```sh
scripts/fetch-firmware.sh        # download IPSWs, verify SHA-1, extract caches
scripts/extract-dylibs.sh        # pull CoreGraphics, ImageIO, ... from the cache
scripts/fetch-pocs.sh           # clone Cinder27 into gitignored pocs/ paths
scripts/regenerate-analysis.sh   # ipsw diff -> analysis/
scripts/decompile-all.sh         # Zword sweep-export -> 27.x/decompiled/*.tsv
scripts/check.sh                 # shell/Python/JSON/link/layout checks
scripts/render-mermaid.sh        # sync/rerender static Mermaid fallbacks
```

`fetch-firmware.sh` is idempotent: existing IPSWs and caches are reused after
the checksum check. The same entry points are available through `make`:
`make setup`, `make fetch`, `make firmware`, `make decompile`, `make diagrams`,
and `make check`.

## Decompiling one binary or function

```sh
# Whole binary -> TSV of pinned pseudocode (default path under 27.x/decompiled/)
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics

# Explicit output
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  -o 27.2/decompiled/CoreGraphics.tsv

# One function as text
scripts/zword-decompile.sh 27.2/extracted_dylibs/libxpc.dylib -f _xpc_retain

# Several functions into one text file
scripts/zword-decompile.sh 27.2/extracted_dylibs/libxpc.dylib \
  -f _xpc_retain -f _xpc_release -o /tmp/xpc-functions.c

# List functions
scripts/zword-decompile.sh 27.2/extracted_dylibs/libxpc.dylib --list

# Find a function or string
scripts/zword-decompile.sh 27.2/extracted_dylibs/libxpc.dylib \
  --find-function xpc_connection --contains
scripts/zword-decompile.sh 27.2/extracted_dylibs/libxpc.dylib \
  --find-string "Connection invalid"

# Whole binary as readable C-like text instead of TSV
scripts/zword-decompile.sh 27.2/extracted_dylibs/libxpc.dylib \
  -o 27.2/decompiled/libxpc.c

# Convert an existing sweep-export TSV
scripts/zword-tsv-to-c.py 27.2/decompiled/libxpc.dylib.tsv \
  27.2/decompiled/libxpc.c

# Compare two builds
scripts/zword-diff.sh 27.0.1/extracted_dylibs/libxpc.dylib \
  27.2/extracted_dylibs/libxpc.dylib --changed
```

## Targeting the shared cache in `data/`

Pass the main dyld cache and select an image with `--image`:

```sh
scripts/zword-decompile.sh \
  27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  --image libxpc.dylib -f _xpc_retain
```

`scripts/zword-decompile.sh` can also take an IPSW path; it extracts the dyld
cache with `ipsw extract --dyld --dyld-arch arm64e` first and then requires
`--image`.

## Zword store

`--store` defaults to the matching version directory:

- `27.0.1/...` -> `27.0.1/.zword/`
- `27.2/...` -> `27.2/.zword/`
- otherwise -> `.zword/` at the repository root

These stores are gitignored. Set `ZWORD=/path/to/zword` to override the CLI
binary. Pinned Zword and Cinder27 revisions live in `versions.env`.

## Optional Cutter GUI

```sh
scripts/open-cutter.sh 27.2/extracted_dylibs/libxpc.dylib
```

Cutter and its bundled rizin are only needed for the GUI. The legacy
`scripts/cutter-decompile.sh` remains for manual comparison but is not used by
`bootstrap.sh` or `decompile-all.sh`.
