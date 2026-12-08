# Generated analysis exports

The exports under `27.0.1/decompiled/` and `27.2/decompiled/` are generated
locally with Zword. They are **not** committed. Generate them with:

```sh
scripts/decompile-all.sh
# or one binary:
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  -o 27.2/decompiled/CoreGraphics.tsv
```

```mermaid
flowchart LR
    bin["Extracted dylib or dyld cache image"] --> sweep["zword sweep-export"]
    sweep --> tsv["27.x/decompiled/*.tsv"]
    tsv --> rows["address | status | base64 pseudocode | JSON"]
    rows --> search["Zword find-function / find-string / callers"]
    bin --> single["zword decompile --text"]
```
<!-- mermaid-static:start docs-decompiled-sources-1 -->
<details>
<summary>View static diagram</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/docs-decompiled-sources-1-dark.svg">
  <img src="diagrams/docs-decompiled-sources-1.svg" alt="Static diagram for docs/decompiled-sources.md">
</picture>

</details>
<!-- mermaid-static:end -->

## What the export contains

`zword sweep-export` writes one TSV row per function:

| Column | Contents |
| --- | --- |
| 1 | function address |
| 2 | sweep status |
| 3 | base64-encoded C-like pseudocode |
| 4 | JSON details: status, coverage, pins, line count |

To turn a TSV into one readable C-like file:

```sh
scripts/zword-tsv-to-c.py 27.2/decompiled/CoreGraphics.tsv \
  27.2/decompiled/CoreGraphics.c
```

For readable text instead of a whole-binary TSV, decompile one function:

```sh
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap
```

The pseudocode has recovered signatures, reconstructed types, and Zword's
inferred names. Names come from Mach-O symbols, imports, Objective-C/Swift
metadata, and inference where no table names a function.

## Searching it

Prefer Zword's indexed queries over grepping the TSV:

```sh
# Function or symbol name
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  --find-function CGPDF --contains

# String and the functions that reference it
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  --find-string "HDRGainMap"

# Callers and their arguments
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  --callers CGPDFGetUserSpaceTransform
scripts/zword-decompile.sh 27.2/extracted_dylibs/CoreGraphics \
  --caller-args CGPDFGetUserSpaceTransform --arg 1
```

The MCP tools `find_function`, `find_string`, `callers`, and `caller_args`
answer the same questions with paging and structured JSON. See
[zword.md](zword.md).

## Comparing versions

Run the same query against `27.0.1/extracted_dylibs/...` and
`27.2/extracted_dylibs/...`, or use the MCP `diff_binaries` tool / CLI:

```sh
zword diff 27.0.1/extracted_dylibs/ImageIO 27.2/extracted_dylibs/ImageIO \
  --store 27.2/.zword
```

The generated `analysis/.../DYLIBS/` reports are still the fastest structural
comparison for the two releases.

## Limitations

- Types are reconstructed. Expect placeholders where the real type is not
  recoverable.
- `arm64e` pointer-authentication instructions are decoded as AArch64; expect
  unusual authenticated-pointer operations.
- Inlining, Swift thunks, and optimized tail calls can make control flow hard
  to follow.
- Output is pseudocode, not valid compilable C.
- Inferred function boundaries and names are marked as inferred; treat a
  missing result from a partial index as inconclusive.

## Recommended workflow

1. Generate only the binary or function you need.
2. Use Zword or MCP queries for fast orientation.
3. Use `callers`, `xrefs`, and `caller_args` to follow the data flow.
4. Open the same function in Cutter only when you want the GUI
   (`scripts/open-cutter.sh <binary>`).
5. Keep notes in Zword annotations or local Cutter project state rather than
   editing generated pseudocode.
