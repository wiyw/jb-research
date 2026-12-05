# jb-research

Reverse-engineering research notes and tooling for iOS, focused on the
`iPhone17,3` (vresearch / virtual device) firmware line. The repository
records the firmware inputs, how to extract and inspect them, and a
version-to-version diff workflow for the iOS 27.0.1 and 27.2 release images.

> **No proprietary code is hosted here.** The IPSWs, extracted Apple dylibs,
> decompiled C, and generated diff reports are **not** committed. A clone
> contains only scripts, documentation, and SHA-1 checksums; running
> `scripts/bootstrap.sh` recreates every artifact locally. This keeps the
> repository free of redistributed firmware and decompiled code.

## Firmware inputs

| iOS | Build | Device | IPSW |
| :-- | :---- | :----- | :--- |
| 27.0.1 | 24A446 | iPhone17,3 | `iPhone17,3_27.0.1_24A446_Restore.ipsw` |
| 27.2 | 24B119 | iPhone17,3 | `iPhone17,3_27.2_24B119_Restore.ipsw` |

SHA-1 checksums are recorded in the per-version `checksums.txt.sha1` files.
The IPSWs and all extracted/decompiled output are excluded from version
control and are regenerated locally.

## Quick start

Requires macOS on Apple Silicon, [`ipsw`](https://blacktop.github.io/ipsw), and
[Cutter](https://cutter.re) (its bundled rizin includes the Ghidra
decompiler).

```sh
brew install ipsw
brew install --cask cutter

# Download + verify the IPSWs, extract the dyld caches and dylibs, and rebuild
# the version diff. Everything lands in gitignored paths.
scripts/bootstrap.sh

# Optional: decompile every extracted dylib to C with Cutter/rz-ghidra.
scripts/bootstrap.sh --decompile
```

Individual steps, and single-binary or single-function decompilation, are in
[scripts/README.md](scripts/README.md) and [docs/cutter.md](docs/cutter.md).

If you already have the `data/` and `extracted_dylibs/` trees, skip the
download:

```sh
scripts/bootstrap.sh --no-firmware --decompile
```

## Repository layout

```
27.0.1/                       iOS 27.0.1 inputs and local work dirs
   checksums.txt.sha1         IPSW checksum (tracked)
   data/                     Downloaded IPSW and cache (ignored)
   extracted_dylibs/         Mach-O arm64e dylibs (ignored)
   decompiled/               Cutter/rz-ghidra C output (ignored)
27.2/                         iOS 27.2 (same layout)
analysis/                     `ipsw diff` reports (ignored)
docs/                         Setup, analysis, and assessment guides
pocs/                         Third-party public PoCs, attributed (tracked)
scripts/                      Local setup, extraction, and decompilation
```

Nothing under `data/`, `extracted_dylibs/`, `decompiled/`, or `analysis/` is
tracked; those trees exist only after running the scripts.

## Public PoCs

`pocs/cinder27/` vendors the public **Cinder27** lab (author `JBJF`,
<https://git.jbjflab.top/admin/cinder27>), which targets iOS 27.0.1 `24A446`.
It contains standalone C triggers and a device harness for 31 of the CVEs in
Apple's iOS 27.2 advisory (`public-cves.json`). It is third-party work with no
stated upstream license and is included with attribution only; see
[pocs/README.md](pocs/README.md) and
[pocs/cinder27/PROVENANCE.md](pocs/cinder27/PROVENANCE.md). It is fixed in
27.2; use it only on a device you own.

## Reverse engineering with Cutter

Binary analysis uses [Cutter](https://cutter.re), which drives rizin and the
Ghidra decompiler through `rz-ghidra`. To inspect a dylib in the GUI:

```sh
scripts/open-cutter.sh 27.2/extracted_dylibs/CoreGraphics
```

Then open the **Decompiler** pane. For headless work, the same engine is
wrapped by `scripts/cutter-decompile.sh`, which can decompile a whole binary or
a single function:

```sh
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO \
  -o 27.2/decompiled/ImageIO.c
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap
scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO --list
```

See [cutter.md](docs/cutter.md) for the workflow and [decompiled-sources.md](docs/decompiled-sources.md)
for how to search and compare the generated C.

## Version analysis

`scripts/regenerate-analysis.sh` runs `ipsw diff` for the two releases into
`analysis/27_0_1_24A446_vs_27_2_24B119/`, comparing the kernel, kexts, Mach-O
images, and the dyld shared cache. The top-level report summarizes:

- Kernel version and build timestamps
- New, removed, and updated kexts
- Per-filesystem, SystemOS, AppOS, and ExclaveOS Mach-O changes
- WebKit and dylib changes in the dyld shared cache

See [analysis.md](docs/analysis.md) for how to generate and read the reports.
For a curated summary, see [findings.md](docs/findings.md); for the AppIntents
security assessment, see [assessment.md](docs/assessment.md). Those documents
contain original commentary and measurements, not firmware excerpts.

## Virtual device

The virtual device is a `vresearch101` iOS guest running through the notarized
[vphone-launchpad](https://github.com/Lakr233/vphone-cli/releases) build on
Apple Silicon. Boot and serial logs are captured locally and are not tracked in
this repository; they include iBoot load messages, kernel panic output, host
security configuration, and the entitlements used for research guests.

Host setup and VM creation: [vphone.md](docs/vphone.md).

## Documentation

| Guide | Contents |
| :---- | :------- |
| [firmware.md](docs/firmware.md) | Download IPSWs, verify checksums, extract the cache and dylibs |
| [cutter.md](docs/cutter.md) | Cutter GUI and headless rizin/rz-ghidra decompilation |
| [binaries.md](docs/binaries.md) | Dylib inventory, UUIDs, checksums, and inspection commands |
| [decompiled-sources.md](docs/decompiled-sources.md) | Structure of the generated C and how to search it |
| [analysis.md](docs/analysis.md) | Generate and read the version diff reports |
| [assessment.md](docs/assessment.md) | AppIntents binary diff and security assessment (27.0.1 to 27.2) |
| [findings.md](docs/findings.md) | Curated 27.0.1 to 27.2 release diff highlights |
| [vphone.md](docs/vphone.md) | Notarized vphone-launchpad setup and VM boot |
| [glossary.md](docs/glossary.md) | Firmware, Mach-O, and tooling terminology |
| [troubleshooting.md](docs/troubleshooting.md) | Common download, extraction, Cutter, and vphone issues |

## License

Released under the GNU Affero General Public License v3.0. See `LICENSE`.

## Disclaimer

These materials are provided for security research and educational purposes
only. Firmware and decompiled code remain the property of their respective
owners. This repository intentionally does not redistribute them.
