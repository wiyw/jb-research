# Firmware acquisition and extraction

The IPSWs, extracted `data/` trees, dylibs, decompiled C, and diff reports are
all excluded from git. A fresh clone contains only scripts and documentation.
Use [`ipsw`](https://blacktop.github.io/ipsw) (blacktop) to download and extract
everything again, or run `scripts/bootstrap.sh`.

```mermaid
flowchart LR
    apple["Apple restore images"] --> ipsw_file["27.x/data<br/>Restore.ipsw"]
    ipsw_file -->|ipsw extract --dyld| cache["dyld_shared_cache_arm64e"]
    cache -->|ipsw dyld extract| dylib["27.x/extracted_dylibs"]
    dylib --> zword["Zword analysis"]
    ipsw_file --> diff["ipsw diff"]
    diff --> report["analysis/ (local)"]
```
<!-- mermaid-static:start docs-firmware-1 -->
<details>
<summary>View static diagram</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/docs-firmware-1-dark.svg">
  <img src="diagrams/docs-firmware-1.svg" alt="Static diagram for docs/firmware.md">
</picture>

</details>
<!-- mermaid-static:end -->

## Install the tooling

```sh
brew install ipsw
```

## Download the IPSWs

Both images are for `iPhone17,3`. Pin the build to make the download
reproducible and write the IPSW into the version's `data/` directory:

```sh
ipsw download ipsw --device iPhone17,3 --build 24A446 --confirm --output 27.0.1/data
ipsw download ipsw --device iPhone17,3 --build 24B119 --confirm --output 27.2/data
```

`--version 27.0.1` / `--version 27.2` also works, but `--build` selects the
exact image recorded in this repo.

The version work trees are local-only. If you keep your own
`checksums.txt.sha1` in a version directory, `scripts/fetch-firmware.sh`
verifies it; otherwise the script downloads the pinned build.

## Extract the dyld shared cache

`ipsw` writes the cache into a `<build>__<device>` folder next to the IPSW:

```sh
ipsw extract --dyld --dyld-arch arm64e \
  --output 27.0.1/data \
  27.0.1/data/iPhone17,3_27.0.1_24A446_Restore.ipsw

ipsw extract --dyld --dyld-arch arm64e \
  --output 27.2/data \
  27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw
```

This produces `27.0.1/data/24A446__iPhone17,3/dyld_shared_cache_arm64e` and
`27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e`, plus the matching
subcache, atlas, and symbols files. Keep the subcaches in the same directory;
`ipsw dyld` reads them automatically.

## Extract individual dylibs

Pass the dyld image name (basename) as the second argument:

```sh
DSC=27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e

ipsw dyld extract "$DSC" CoreGraphics  -o 27.2/extracted_dylibs
ipsw dyld extract "$DSC" ImageIO       -o 27.2/extracted_dylibs
ipsw dyld extract "$DSC" IMCore        -o 27.2/extracted_dylibs
ipsw dyld extract "$DSC" IMDPersistence -o 27.2/extracted_dylibs
ipsw dyld extract "$DSC" libxpc.dylib  -o 27.2/extracted_dylibs
```

Repeat with the `24A446__iPhone17,3` cache for the 27.0.1 copies. The result
is an `arm64e` Mach-O shared library per image, ready for Zword
(`scripts/zword-decompile.sh <binary>`) or the optional Cutter GUI (see
[zword.md](zword.md) and [cutter.md](cutter.md)).

`CoreGraphics`, `ImageIO`, `IMCore`, `IMDPersistence`, and `libxpc.dylib` are
the default set in `scripts/binaries.txt`. The `data/` and
`extracted_dylibs/` directories are local-only and ignored by git; they are
never redistributed.

## Reproduce the diff report

```sh
ipsw diff \
  27.0.1/data/iPhone17,3_27.0.1_24A446_Restore.ipsw \
  27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw \
  --output analysis/27_0_1_24A446_vs_27_2_24B119 \
  --markdown --fw
```

See [analysis.md](analysis.md) for how to read the generated reports.
