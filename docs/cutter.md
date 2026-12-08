# Cutter GUI (optional visual fallback)

Cutter is **not** part of the primary analysis workflow. Use
[Zword](zword.md) for headless decompilation, indexing, and CVE triage. This
page covers visual inspection only.

```mermaid
flowchart LR
    bin["Extracted dylib"] --> open["scripts/open-cutter.sh"]
    open --> gui["Cutter GUI"]
    gui --> project["Local Cutter/rizin project"]
    bin --> zword["Zword CLI / MCP<br/>(primary headless)"]
```
<!-- mermaid-static:start docs-cutter-1 -->
<details>
<summary>View static diagram</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/docs-cutter-1-dark.svg">
  <img src="diagrams/docs-cutter-1.svg" alt="Static diagram for docs/cutter.md">
</picture>

</details>
<!-- mermaid-static:end -->

## Install

```sh
brew install --cask cutter
```

Cutter bundles its own rizin and `rz-ghidra` under
`/Applications/Cutter.app/Contents/Resources`; no separate rizin install is
needed for the GUI.

## Open a binary

Extract the dylibs first, then open one:

```sh
scripts/bootstrap.sh --no-decompile
scripts/open-cutter.sh 27.2/extracted_dylibs/CoreGraphics
```

In Cutter:

1. Accept the detected format (Mach-O `arm64e`). Do not treat the standalone
   dylib as a dyld shared cache; it was extracted from the cache already.
2. Let analysis finish (CoreGraphics and ImageIO take several minutes).
3. Open the **Decompiler** pane to read the current function.
4. Rename functions and retype variables in the GUI as needed.

Cutter project files are local state and are not tracked.

## Legacy headless Cutter path

`scripts/cutter-decompile.sh` remains available for manual comparison, but it
is not used by `scripts/bootstrap.sh` or `scripts/decompile-all.sh`. The
supported headless workflow is `scripts/zword-decompile.sh`.
