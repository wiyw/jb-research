# Zword workflow

[Zword](https://github.com/sai2fast/zword) is the primary headless
reverse-engineering tool for this repository. It decompiles Mach-O images,
dyld shared caches, IPSWs, and kernelcaches, and `zword-mcp` exposes the same
operations to MCP clients.

Cutter is optional and used only for visual GUI inspection
([cutter.md](cutter.md)).

```mermaid
flowchart LR
    input["Dylib / dyld cache / IPSW"] --> wrapper["scripts/zword-decompile.sh"]
    wrapper --> cli["zword CLI"]
    input --> mcp["zword-mcp"]
    roots["--import-root<br/>27.0.1 + 27.2"] --> mcp
    cli --> store[("27.x/.zword")]
    mcp --> store
    store --> answer["functions, xrefs, callers, pseudocode"]
```
<!-- mermaid-static:start docs-zword-1 -->
<details>
<summary>View static diagram</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/docs-zword-1-dark.svg">
  <img src="diagrams/docs-zword-1.svg" alt="Static diagram for docs/zword.md">
</picture>

</details>
<!-- mermaid-static:end -->

## Install

Rust 1.98 or newer is required. Keep `~/.cargo/bin` on `PATH`.
`scripts/setup.sh` prepares Rust/Zword and registers the MCP server on a new
macOS host. `versions.env` pins the Zword and Cinder27 revisions used by
`setup.sh` and `fetch-pocs.sh`. To do it manually:

```sh
cargo install --locked --git https://github.com/sai2fast/zword \
  --bin zword --bin zword-mcp
zword --version
zword-mcp --version
```

Register the MCP server with the clients installed on the machine:

```sh
zword-mcp setup
```

`setup` detects Claude Code, Claude Desktop and Cursor, creates a store and
import root, and never replaces an existing entry without `--force`.

## MCP import roots

`--import-root` is the only directory an MCP client may read samples from. It
is repeatable when the server is started directly:

```sh
# One root covering both 27.0.1/ and 27.2/ in this repository.
zword-mcp setup --store "$PWD/.zword" --import-root "$PWD"

# Tighter alternative: two explicit roots (edit the client entry or run the
# server directly, because `setup` records one root).
zword-mcp --store "$PWD/.zword" \
  --import-root "$PWD/27.0.1" \
  --import-root "$PWD/27.2"
```

With either form, the agent can query extracted dylibs under
`extracted_dylibs/` and raw IPSW/dyld-cache files under `data/`. Give the import
root only files that should be readable by every client of that store; do not
use a home directory.

## Stores

Zword keeps durable analysis under `--store`. `scripts/zword-decompile.sh`
selects it automatically:

- target under `27.0.1/` -> `27.0.1/.zword/`
- target under `27.2/` -> `27.2/.zword/`
- anything else -> `.zword/` at the repository root

All of these are gitignored. Override with `--store DIR` when needed.

## CLI wrapper

`scripts/zword-decompile.sh` wraps the common operations:

```sh
# One function as C pseudocode.
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap

# Whole binary as a TSV of pinned pseudocode.
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  -o 27.2/decompiled/ImageIO.tsv

# Function inventory and searches.
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO --list
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  --find-function IIO --contains
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  --find-string "Unexpected EOF"

# Cross-references and metadata.
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO --callers IIOGetHDRGainMap
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  --caller-args IIOGetHDRGainMap --arg 1
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO --metadata
```

A whole-binary export whose output ends in `.c` is decoded from Zword's sweep
TSV into readable pseudocode. An existing TSV can be converted directly:

```sh
scripts/zword-tsv-to-c.py 27.2/decompiled/ImageIO.tsv 27.2/decompiled/ImageIO.c
```

## Comparing two builds

`scripts/zword-diff.sh` wraps `zword diff` (MCP tool `diff_binaries`):

```sh
scripts/zword-diff.sh 27.0.1/extracted_dylibs/ImageIO 27.2/extracted_dylibs/ImageIO
scripts/zword-diff.sh 27.0.1/extracted_dylibs/ImageIO 27.2/extracted_dylibs/ImageIO \
  --changed --name-contains HDR
scripts/zword-diff.sh 27.0.1/extracted_dylibs/ImageIO 27.2/extracted_dylibs/ImageIO \
  --pair IIOGetHDRGainMap
```

The default store for a cross-version diff is `.zword/` at the repository root;
pass `--store 27.2/.zword` to reuse a version store.

## Targeting the shared cache or an IPSW

Pass the main dyld cache path and select an image with `--image`:

```sh
scripts/zword-decompile.sh \
  27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  --image ImageIO -f IIOGetHDRGainMap
```

The wrapper pins the image through `zword dyld-cache ... select`, then uses the
returned binary ID. For an IPSW, it first extracts the dyld cache with
`ipsw extract --dyld --dyld-arch arm64e` into the matching `27.x/data/`, then
treats it as a cache target:

```sh
scripts/zword-decompile.sh \
  27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw \
  --image ImageIO -l
```

## MCP tools

Prefer the MCP tools when triaging CVEs or diffing `27.0.1` against `27.2`:

| Task | Tool |
| --- | --- |
| Locate a symbol | `find_function` |
| Read one function | `decompile` |
| Who calls it | `callers` |
| What callers pass | `caller_args` |
| Locate a string | `find_string` |
| ObjC/Swift metadata | `metadata` |
| Compare two builds | `diff_binaries` |
| References to a symbol/address | `xrefs` |

`zword-mcp` offers a compact catalog by default. Use `discover_tools` and
`invoke_tool` for specialist operations, or start the server with `--tools all`
to expose every tool directly.

## CLI reference

Use the installed version's own help for exact flags:

```sh
zword --help
zword decompile --help
zword sweep-export --help
zword dyld-cache --help
zword-mcp --help
```
