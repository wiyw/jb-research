# Scripts

These scripts reconstruct every local artifact from the pinned firmware. None
of the generated output is committed: the IPSWs, extracted dylibs, decompiled
C, and diff reports are all gitignored because they contain Apple binaries or
derived code.

## Requirements

- macOS on Apple Silicon (the tracked dylibs are `arm64e`)
- [`ipsw`](https://blacktop.github.io/ipsw): `brew install ipsw`
- [Cutter](https://cutter.re) for decompilation: `brew install --cask cutter`
  (its bundled rizin includes the rz-ghidra decompiler)
- `rizin` on `PATH` is also accepted; set `RIZIN=/path/to/rizin` to override

## One-shot setup

```sh
scripts/bootstrap.sh              # download + verify + extract + diff
scripts/bootstrap.sh --decompile  # also decompile every dylib to C
```

## Individual steps

```sh
scripts/fetch-firmware.sh        # download IPSWs, verify SHA-1, extract caches
scripts/extract-dylibs.sh        # pull CoreGraphics, ImageIO, ... from the cache
scripts/regenerate-analysis.sh   # ipsw diff -> analysis/
scripts/decompile-all.sh         # Cutter/rz-ghidra -> 27.x/decompiled/*.c
```

`fetch-firmware.sh` is idempotent: existing IPSWs and caches are reused after
the checksum check.

## Decompiling one binary or function

```sh
# Whole binary -> C (default output is <binary>.c)
scripts/cutter-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  -o 27.2/decompiled/CoreGraphics.c

# One function by symbol or address
scripts/cutter-decompile.sh 27.2/extracted_dylibs/libxpc.dylib \
  -f sym._xpc_retain

# List functions
scripts/cutter-decompile.sh 27.2/extracted_dylibs/libxpc.dylib --list

# Open in the Cutter GUI
scripts/open-cutter.sh 27.2/extracted_dylibs/libxpc.dylib
```

The headless decompiler uses the same rz-ghidra engine as Cutter's decompiler
pane, so results match the GUI. For large libraries, prefer decompiling a
single function while investigating instead of the whole program.

## How rizin is located

1. `$RIZIN`, if set and executable
2. `rizin` on `PATH`
3. the rizin bundled in `Cutter.app` (copied to
   `~/.cache/jb-research/cutter-rizin` and re-signed so its `@rpath` resolves
   outside the bundle)

When the Cutter fallback is used, the scripts also set `RZ_LIB_PLUGINS` and
`ghidra.sleighhome` to the bundle's plugin and Sleigh directories.
