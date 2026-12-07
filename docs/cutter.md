# Cutter / rizin workflow

Binary analysis in this repository uses [Cutter](https://cutter.re), the Qt GUI
for [rizin](https://rizin.re). Cutter ships `rz-ghidra`, which runs the Ghidra
decompiler against rizin's analysis. That is the decompiler pane in the GUI and
the engine behind the headless scripts.

The old Ghidra project workflow is gone. No Ghidra project, decompiled C, or
extracted dylib is tracked; everything is generated locally.

## Install

```sh
brew install --cask cutter
```

Cutter bundles a matching rizin binary and the rz-ghidra plugin under
`/Applications/Cutter.app/Contents/Resources`. The scripts use that bundle by
default, so a separate `rizin` install is optional.

Extract the dylibs first:

```sh
scripts/bootstrap.sh --no-decompile
```

## GUI analysis

```sh
scripts/open-cutter.sh 27.2/extracted_dylibs/CoreGraphics
```

In Cutter:

1. Accept the detected format (Mach-O `arm64e`). Do not treat the standalone
   dylib as a dyld shared cache; it was extracted from the cache already.
2. Let the default analysis finish (CoreGraphics and ImageIO take several
   minutes).
3. Open the **Decompiler** pane to read the current function.
4. Rename functions and retype variables in the GUI as you identify them. Save
   the Cutter/rizin project locally if you want to keep annotations.

Cutter project files are local state. They are not tracked.

## Headless decompilation

`scripts/cutter-decompile.sh` wraps rizin + rz-ghidra:

```sh
# Whole binary -> C (default output is <binary>.c)
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO \
  -o 27.2/decompiled/ImageIO.c

# One function by symbol or address
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap

# Several functions
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO \
  -f sym.foo -f sym.bar -o /tmp/imageio-subset.c

# List analyzed functions
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO --list
```

To decompile the whole configured dylib set for both versions:

```sh
scripts/decompile-all.sh
```

Whole-program output is large (tens of megabytes) and can take a while. During
investigation, decompile the specific function you need instead.

## How the bundled rizin is used

Cutter's `rizin` is a hardened binary whose rpath is `$ORIGIN/../lib`. dyld
refuses that relative rpath outside the app bundle, so `scripts/lib/common.sh`
caches a re-signed copy at `~/.cache/jb-research/cutter-rizin/rizin` with an
absolute rpath. It also sets:

- `RZ_LIB_PLUGINS=/Applications/Cutter.app/Contents/Resources/lib/rizin/plugins`
- `ghidra.sleighhome=.../plugins/rz_ghidra_sleigh`

Override the toolchain when needed:

```sh
RIZIN="$(command -v rizin)" scripts/cutter-decompile.sh <binary>
CUTTER_APP=/path/to/Cutter.app scripts/open-cutter.sh <binary>
```

If you use a standalone rizin install, install the rz-ghidra plugin and point
`GHIDRA_SLEIGH` at its Sleigh directory.

## Rebuilding a clean copy

```sh
# 1. Fetch and extract firmware (see firmware.md)
scripts/fetch-firmware.sh
scripts/extract-dylibs.sh

# 2. Inspect in the GUI, or decompile headlessly
scripts/open-cutter.sh 27.2/extracted_dylibs/CoreGraphics
scripts/cutter-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  -o 27.2/decompiled/CoreGraphics.c
```

## Notes

- rizin disassembles `arm64e` pointer-authentication instructions as ordinary
  AArch64; expect unusual authenticated-pointer operations.
- The binaries are stripped of source-level names. Renamed symbols and types
  live only in local Cutter/rizin project state.
- Generated C is pseudocode with reconstructed types (`undefined`,
  `undefined4`, placeholder structs). It is meant to be read and searched, not
  compiled.
- The `decompiled/` tree is local-only and gitignored; `analysis/` reports are tracked.
