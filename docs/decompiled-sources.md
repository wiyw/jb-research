# Decompiled sources

The C files under `27.0.1/decompiled/` and `27.2/decompiled/` are generated
locally with Cutter's rizin + rz-ghidra (the Ghidra decompiler). They are
**not** committed. Generate them with:

```sh
scripts/decompile-all.sh
# or one binary:
scripts/cutter-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  -o 27.2/decompiled/CoreGraphics.c
```

Output is a concatenation of every analyzed function, produced by
`pdg @@F` in rizin. It is pseudocode meant to be searched and read, not built.

## What the export contains

Each function is emitted with its recovered signature, for example:

```c
int64_t sym._xpc_retain(int64_t param_1)
{
    code *UNRECOVERED_JUMPTABLE_00;
    uint64_t uVar1;
    ...
}
```

Names come from whatever symbols survived in the shared cache. Demangled
C++/Swift names appear when available; unnamed code is `fcn.<address>`, and
imports/Objective-C methods keep `sym.*` names. `rz-ghidra` also emits
`// WARNING:` comments for bad control flow, missing calling conventions, and
unmapped variables.

## Searching it

```sh
# Locate a symbol or family
grep -n 'CGPDF' 27.2/decompiled/CoreGraphics.c | head -40
grep -n 'DisplayList' 27.2/decompiled/CoreGraphics.c | head -40

# Find a function body by a name fragment
grep -n 'readAnnotations' 27.2/decompiled/CoreGraphics.c

# ImageIO HDR and metadata paths
grep -n 'HDRGainMap' 27.2/decompiled/ImageIO.c | head
grep -n 'IIODictionary' 27.2/decompiled/ImageIO.c | head
```

Search the two versions and diff the hits to spot changed logic:

```sh
grep -n 'HDRGainMap' 27.0.1/decompiled/ImageIO.c
grep -n 'HDRGainMap' 27.2/decompiled/ImageIO.c
```

For structural comparisons, the generated `analysis/.../DYLIBS/` reports are
faster than diffing million-line C files.

## Limitations

- Types are reconstructed. Expect `undefined`, `undefined4`, `long`, and
  placeholder structs where the real type is not recoverable.
- `arm64e` pointer-authentication instructions are disassembled as ordinary
  AArch64; authenticated pointer operations may look unusual.
- Inlining, Swift thunks, and optimized tail calls can make control flow hard
  to follow.
- Output is not valid, compilable C. Do not try to build it.
- Names reflect what rizin recovered. Unnamed functions appear as
  `fcn.<address>` and improve only if you rename them in Cutter.

## Recommended workflow

1. Generate only the binaries or functions you need.
2. Use the C for fast text search and orientation.
3. Open the same function in Cutter (`scripts/open-cutter.sh <binary>`) to
   follow references, rename symbols, and retype variables.
4. Keep notes in local Cutter/rizin project state rather than editing the
   generated C.
5. Re-run `cutter-decompile.sh` for a fresh snapshot after analysis changes.

See [cutter.md](cutter.md) for the GUI and headless workflow.
