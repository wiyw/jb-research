# jb-research

Reverse-engineering research notes and tooling for iOS, focused on the
`iPhone17,3` (vresearch / virtual device) firmware line. The repository
records the firmware inputs, how to extract and inspect them, and a
version-to-version diff workflow for the iOS 27.0.1 and 27.2 release images.

> **Platform:** This repository's scripts, VM workflow, and Zword tooling
> require macOS on Apple Silicon. Linux and Windows are not supported.

> **No proprietary code is hosted here.** The IPSWs, extracted Apple dylibs,
> decompiled C, and generated diff reports are **not** committed. A clone
> contains only scripts and documentation; running `scripts/bootstrap.sh`
> recreates every artifact locally. This keeps the repository free of
> redistributed firmware and decompiled code.

## Firmware inputs

| iOS | Build | Device | IPSW |
| :-- | :---- | :----- | :--- |
| 27.0.1 | 24A446 | iPhone17,3 | `iPhone17,3_27.0.1_24A446_Restore.ipsw` |
| 27.2 | 24B119 | iPhone17,3 | `iPhone17,3_27.2_24B119_Restore.ipsw` |

Both version directories are local-only and gitignored. The fetch script
downloads the pinned builds and, if a local `checksums.txt.sha1` exists, verifies
it; all extracted and decompiled output is regenerated locally.

## Quick start

> **Prerequisites:** macOS 15+ on Apple Silicon. Budget at least **40 GB free**
> (60 GB recommended): the two IPSWs are about 23 GB, and the extracted cache
> trees bring each version directory to roughly 18-19 GB. At a typical US
> connection speed of 170-320 Mbps, the IPSW download is roughly 10-18 minutes;
> expect about **25-50 minutes** for `scripts/bootstrap.sh` including extraction
> and diffing, and longer on slower links. `--decompile` adds several minutes per
> large dylib.

```sh
# Installs tools, fetches IPSWs + Cinder27 PoCs, extracts dylibs, and prepares
# the analysis. Prints any remaining manual steps.
scripts/setup.sh

# Optional: export pseudocode for every extracted dylib with Zword.
scripts/decompile-all.sh

# Optional: Cutter GUI fallback.
brew install --cask cutter
```

Individual steps, and single-binary or single-function decompilation, are in
[scripts/README.md](scripts/README.md) and [docs/zword.md](docs/zword.md).
Cutter GUI usage is in [docs/cutter.md](docs/cutter.md); the device test flow is
in [docs/testing.md](docs/testing.md).

## How it fits together

```mermaid
flowchart TD
    subgraph Host["Host setup"]
        setup["scripts/setup.sh"]
        tools["ipsw · Zword · jq · git"]
        mcp["zword-mcp setup"]
        setup --> tools
        setup --> mcp
    end

    subgraph Firmware["Apple firmware (local only)"]
        ipsw["27.x/data<br/>IPSWs + dyld caches"]
        dylibs["27.x/extracted_dylibs"]
        ipsw --> dylibs
    end

    subgraph PoCs["PoC and research layers"]
        fetch["scripts/fetch-pocs.sh"]
        upstream["pocs/external<br/>(fetched)"]
        harness["vphone harness"]
        sweep["device sweep"]
        logs["research/logs + writeups"]
        fetch --> upstream --> harness --> sweep --> logs
    end

    subgraph Analysis["Analysis"]
        zword["Zword CLI / MCP"]
        store[("27.x/.zword")]
        exports["27.x/decompiled"]
        cutter["Cutter GUI<br/>(optional)"]
        diff["ipsw diff"]
        report["analysis/<br/>(local)"]
        zword --> store
        zword --> exports
        diff --> report
    end

    tools --> zword
    mcp --> zword
    dylibs --> zword
    dylibs --> cutter
    dylibs --> diff
```
<!-- mermaid-static:start readme-1 -->
<details>
<summary>View static diagram</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/diagrams/readme-1-dark.svg">
  <img src="docs/diagrams/readme-1.svg" alt="Static diagram for README.md">
</picture>

</details>
<!-- mermaid-static:end -->

## What it produces

The generated diff report summarizes the two releases like this:

| Area | New | Removed | Updated |
| :--- | --: | ------: | ------: |
| filesystem | 78 | 18 | 2006 |
| SystemOS | 0 | 2 | 15 |
| AppOS | 0 | 0 | 11 |
| ExclaveOS | 0 | 3 | 12 |

The dyld shared cache grew from 4,695 to 4,770 images, 77 to 81 subcaches, and
5 GB to 6 GB of shared region. See [docs/findings.md](docs/findings.md) for the
curated summary.

Zword writes exports under gitignored `27.x/decompiled/`. A single-function
query prints C-like pseudocode; the shape is:

```sh
$ scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -f <function>
// assumes: <calling convention and inferred arguments>
<recovered return type> <function>(<arguments>) {
    ...
}
```

## Checks

`make check` (or `scripts/check.sh`) validates shell syntax, shellcheck,
Python compilation, JSON/JSONL, relative Markdown links, PoC layout, and
English-only Markdown. The lint workflow runs on pushes and pull requests.

If you already have the `data/` and `extracted_dylibs/` trees, skip the
download:

```sh
scripts/bootstrap.sh --no-firmware --decompile
```

## Repository layout

```
27.0.1/                       iOS 27.0.1 local work dir (ignored)
   data/                     Downloaded IPSW and cache
   extracted_dylibs/         Mach-O arm64e dylibs
   decompiled/               Zword pseudocode exports
27.2/                         iOS 27.2 (same layout)
analysis/                     `ipsw diff` reports (generated, ignored)
docs/                         Setup, analysis, and assessment guides
pocs/                         PoC code (tracked)
  original/                   Original local PoCs
  external/                   Third-party repositories fetched locally
research/                     CVE writeups, automation, and device logs (tracked)
scripts/                      Local setup, extraction, and decompilation
```

The `27.0.1/` and `27.2/` trees are gitignored, as is `analysis/`; nothing under
`data/`, `extracted_dylibs/`, `decompiled/`, or `analysis/` is tracked. Those
trees exist only after running the scripts. `analysis/` holds text reports
generated by `ipsw diff` and is regenerated by `scripts/setup.sh`.

## Public PoCs

The local research layer covers the public **Cinder27** lab (author `JBJF`,
<https://jbjflab.top>), which targets iOS 27.0.1 `24A446`. Cinder27's unlicensed
PoC source is **not redistributed** here; fetch it and the other referenced
projects locally with:

```sh
scripts/fetch-pocs.sh
```

The writeups cover 39 of the CVEs in Apple's iOS 27.2 advisory
(`public-cves.json`), including the 2026-10-31 arrivals
(`CVE-2026-112621`, `CVE-2026-112705`, `CVE-2026-84636`). CVE writeups live in
`research/cves/CVE-<id>.md`, module writeups in `research/<module>.md`, and the
generated index is [research/INDEX.md](research/INDEX.md); the device sweep is in
`research/logs/`. External public reproductions are linked (with their
licenses) from `research/automation/external-pocs.json` and appear in the
generated CVE writeups. See [pocs/README.md](pocs/README.md),
[pocs/external/README.md](pocs/external/README.md), and
[pocs/external/PROVENANCE.md](pocs/external/PROVENANCE.md). Use upstream PoCs
only on a device you own.

### Original local PoCs

These are this repository's own AGPL-3.0 code, not Cinder27 material:

- [CFF2 charstring probe](pocs/original/font-cff2/README.md): generates CFF2
  `blend`/`vsindex` stress fonts and loads them through CoreText. On the iOS
  27.0.1 test VM, the plain control produced a glyph path; the blend variants
  produced no path and no crash.
- [IOSurface race probe](pocs/original/iosurface-race/README.md): concurrent
  surface creation, locking, property churn, and user-client teardown. Multiple
  VM runs completed without a panic.
- [spec revoke race probe](pocs/original/spec-revoke-race/README.md): races pty
  ioctls against repeated `revoke()` calls. A 30-second VM run completed without
  a panic.
- [HEVC parameter-set count probe](pocs/original/hevc-paramset-probe/README.md):
  confirms 18,432 duplicated parameter sets are accepted and a decompression
  session is created on 27.0.1, with no crash.
- [AVE property probe](pocs/original/ave-property-probe/README.md): sweeps
  VideoToolbox HEVC encoder properties and can submit frames for one chosen
  property. `NumberOfSlices=16` encoded four frames without a crash.
- [Mach port-descriptor probe](pocs/original/mach-port-desc/README.md): sends
  inline port descriptors in growing messages; 8,192 were accepted, 16,384 were
  refused, with no panic.
- [IOSurface registration race probe](pocs/original/iosurface-register-race/README.md):
  async selector-17 registration plus lock pressure and teardown. 200 VM
  iterations completed without a panic.
- [HEVC SPS decode probe](pocs/original/hevc-sps-decode-probe/README.md):
  decodes a real HEVC slice against deliberately inconsistent SPS dimensions.
  Sessions were created for six variants, but the decoder callback rejected all
  of them with `0xffffcd93` and no image; no panic.

## Reverse engineering with Zword

[Zword](https://github.com/sai2fast/zword) is the primary headless decompiler.
`scripts/zword-decompile.sh` keeps its analysis store under the matching
`27.x/.zword/` directory (gitignored) and can target extracted dylibs, a dyld
shared cache image in `data/`, or an IPSW:

```sh
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  -o 27.2/decompiled/ImageIO.tsv
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO --list
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  --find-string "Unexpected EOF"
scripts/zword-decompile.sh 27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  --image ImageIO -f IIOGetHDRGainMap
```

`zword-mcp` exposes the same operations (`find_function`, `decompile`,
`callers`, `caller_args`, `find_string`, `metadata`, `diff_binaries`) to MCP
clients. See [zword.md](docs/zword.md) for the full workflow and
[decompiled-sources.md](docs/decompiled-sources.md) for how to search exports.

## Visual GUI inspection (optional)

Cutter is not required. Use it only when you want the GUI:

```sh
scripts/open-cutter.sh 27.2/extracted_dylibs/CoreGraphics
```

Then open the **Decompiler** pane. See [cutter.md](docs/cutter.md).

## Version analysis

`scripts/regenerate-analysis.sh` runs `ipsw diff` for the two releases into
`analysis/27_0_1_24A446_vs_27_2_24B119/`, comparing the kernel, kexts, Mach-O
images, and the dyld shared cache. The report is local-only and gitignored;
`scripts/setup.sh`/`scripts/bootstrap.sh` regenerate it automatically. The
generated reports are also published for browsing at
[wiyw/jb-research-analysis](https://github.com/wiyw/jb-research-analysis)
(CC0-1.0); regenerate locally for the authoritative current diff. The top-level
report summarizes:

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

Host setup and VM creation: [vphone.md](docs/vphone.md). After boot, install the
guest bootstrap and run the harness per [testing.md](docs/testing.md).

## Documentation

| Guide | Contents |
| :---- | :------- |
| [firmware.md](docs/firmware.md) | Download IPSWs, verify checksums, extract the cache and dylibs |
| [zword.md](docs/zword.md) | Zword CLI/MCP workflow, stores, dyld-cache targeting, and MCP setup |
| [cutter.md](docs/cutter.md) | Optional Cutter GUI for visual inspection |
| [binaries.md](docs/binaries.md) | Dylib inventory, UUIDs, checksums, and inspection commands |
| [decompiled-sources.md](docs/decompiled-sources.md) | Structure of Zword exports and how to search them |
| [testing.md](docs/testing.md) | End-to-end vphone harness build, sweep, summarization, and decompile flow |
| [public-sources.md](docs/public-sources.md) | Public iOS 27.0.1 research repositories consulted or tried |
| [iosurface-uaf-panic.md](docs/iosurface-uaf-panic.md) | Observed IOSurface UAF kernel panic and its limits |
| [kernel-probe-results.md](docs/kernel-probe-results.md) | Summary of local kernel probes and KWR assessment |
| [analysis.md](docs/analysis.md) | Generate and read the version diff reports |
| [assessment.md](docs/assessment.md) | AppIntents binary diff and security assessment (27.0.1 to 27.2) |
| [findings.md](docs/findings.md) | Curated 27.0.1 to 27.2 release diff highlights |
| [vphone.md](docs/vphone.md) | Notarized vphone-launchpad setup and VM boot |
| [glossary.md](docs/glossary.md) | Firmware, Mach-O, and tooling terminology |
| [troubleshooting.md](docs/troubleshooting.md) | Common download, extraction, Zword, Cutter, and vphone issues |

## License

The original contents of this repository (scripts, documentation, analysis,
and automation) are released under the GNU Affero General Public License v3.0.
See `LICENSE` and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Cinder27's PoC code and related upstream material under `pocs/` are third-party
work and are **not** owned by this repository's author. They are not
redistributed here and are not covered by that license: `scripts/fetch-pocs.sh`
fetches them locally, and Cinder27 declares no upstream license. Local additions
under `pocs/original/` and `research/` are part of this repository's
AGPL-licensed contents. See `pocs/README.md` and `pocs/external/PROVENANCE.md`.

## Disclaimer

These materials are provided for security research and educational purposes
only. Firmware and decompiled code remain the property of their respective
owners. This repository intentionally does not redistribute them.
