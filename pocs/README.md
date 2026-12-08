# Public PoCs (third-party, fetched locally)

This directory keeps the local research layer for the public **Cinder27** lab
(author `JBJF`, <https://jbjflab.top>) that targets iOS 27.0.1 `24A446`.
Cinder27's PoC source is **not redistributed** in this repository.

## Source note

Cinder27 declares no upstream license, so its source stays out of version
control. Fetch it locally into the gitignored paths with:

```sh
scripts/fetch-pocs.sh
```

The fetch script clones <https://git.jbjflab.top/admin/cinder27.git> into
`pocs/.cinder27-src` and restores the upstream files where the local harness and
automation expect them. Pin a revision with `CINDER27_COMMIT=<sha>`; the default
pin is in `../versions.env`.

The tracked files in this directory are local additions: CVE and module
writeups, `INDEX.md`, `automation/`, device logs, `README.md`, and
`PROVENANCE.md`. The upstream README is available locally after fetching as
`CINDER27-README.md`.

## Layout

| Path | Contents |
| --- | --- |
| `cves/CVE-<id>.md` | Local writeup for that CVE (result, crash, source notes) |
| `<module>.md` | Local writeup for a module without a CVE number |
| `automation/` | Module list, writeup/coverage generators, external-PoC links |
| `local/` | Original local probes (AGPL-3.0), such as the CFF2 charstring stress harness |
| `logs/` | Device sweep results, crash reports, `VALIDATION.md`, annotations |
| `INDEX.md` | Generated index of all writeups |
| `cves/CVE-<id>/` | Fetched upstream trigger/harness/seed source (ignored) |
| `<module>/` | Fetched upstream module code (ignored) |
| `Sources/`, `scripts/`, `Resources/`, `Info.plist` | Fetched upstream app harness (ignored) |
| `docs/`, `tools/` | Fetched upstream reference notes and helpers (ignored) |
| `CINDER27-README.md` | Fetched upstream README (ignored) |

`docs/` here is upstream Cinder27 reference material after fetching; the
repository's own research docs are in [`../docs/`](../docs/).

## Cinder27

- Upstream site: <https://jbjflab.top>
- Git source: <https://git.jbjflab.top/admin/cinder27>
- Author/owner: `admin` / `JBJF` (commit author)
- Base commit: `7949c7ce9fab8139e961058d8ddd60b2bae47a09` (2026-10-29)
- Updated snapshot: `fc17f7af7d88add68afd265883956504453e52f8` (2026-10-31)
- License: **none declared upstream.** All rights remain with the upstream
  author. The code is fetched locally for security research only; it is not
  relicensed or redistributed by this repository. If you are the author and
  want it handled differently, open an issue.

Cinder27 is an iOS 17.0–27.1 vulnerability-verification lab whose primary target
is iOS 27.0.1 / `24A446`. It ships CVE folders and no-CVE module folders, each
with standalone triggers, a Swift version for the app harness, and (for some) a
Python seed builder.

## Ownership

The imported Cinder27 material is not owned by this repository's author. Local
additions under `pocs/` (writeups, `INDEX.md`, `automation/`, and the local log
records) are part of this repository's AGPL-3.0-licensed contents.

## CVEs covered

The generated [`INDEX.md`](INDEX.md) and the per-CVE writeups are authoritative.
The main set covered by the writeups:

| CVE | Component | Bug class (upstream) |
| --- | --- | --- |
| CVE-2026-112415 | AppleAVD | MVHEVC layer id out of range (OOB read) |
| CVE-2026-112416 | AppleAVD | AVC slice count cap missing (OOB write) |
| CVE-2026-112485 | Model I/O | USDA declaration nesting depth (OOB read) |
| CVE-2026-112488 | ImageIO | TIFF directory entry allocation 32-bit truncation (OOB write) |
| CVE-2026-112507 | Kernel | `ipc_port` request-table index race (UAF) |
| CVE-2026-112515 | IOHIDFamily | preparsed data table index (OOB read) |
| CVE-2026-112522 | libarchive | ISO9660 Joliet pathname heap overflow (OOB write) |
| CVE-2026-112546 | Audio | HOA spatial audio coefficient OOB read |
| CVE-2026-112554 | IOStorageFamily | GPT partition name kernel OOB read |
| CVE-2026-112571 | ImageIO | EXIF UserComment short read (info leak) |
| CVE-2026-112610 | CoreGraphics | PDF CMap `/UseCMap` recursion OOB write |
| CVE-2026-112611 | CoreGraphics | Type-5 shading stack overflow (OOB write) |
| CVE-2026-112619 | Calendar | attachment unzip containment (OOB write) |
| CVE-2026-112621 | LinkPresentation | animated HEIC frame size mismatch (OOB write) |
| CVE-2026-112625 | ImageIO | KTX2 dimension/level arithmetic overflow |
| CVE-2026-112627 | ImageIO | BC7 texture mip truncation (OOB read) |
| CVE-2026-112629 | ImageIO | GPS IFD value offset OOB read |
| CVE-2026-112630 | ImageIO | APNG fcTL truncation (uninitialised stack geometry) |
| CVE-2026-112632 | ImageIO | TIFF truncated strip (uninitialised heap) |
| CVE-2026-112633 | ImageIO | TIFF planar scatter OOB write |
| CVE-2026-112634 | ImageIO | JPEG marker length OOB read |
| CVE-2026-112638 | CoreAudio | LC3 decoder input buffer overflow (OOB write) |
| CVE-2026-112646 | SpringBoard | stashed layout name validation (OOB write) |
| CVE-2026-112656 | CoreText | GDEF ligature caret offset-chain OOB read |
| CVE-2026-112683 | FontParser | CFF Type2 charstring operand stack overflow (OOB write) |
| CVE-2026-112688 | CoreMedia | Dolby Vision RPU metadata block array overrun (OOB write) |
| CVE-2026-112696 | Apple Neural Engine | ANE kernel interface reachability (OOB write) |
| CVE-2026-112705 | AVEVideoEncoder | `NumberOfTemporalLayers` overflow (kernel OOB write) |
| CVE-2026-112706 | CoreMedia | bytestream XPC cross-sandbox fd acquisition |
| CVE-2026-113907 | CoreAudio | AVHaptic custom audio event format validation (OOB write) |
| CVE-2026-113910 | Compression | decmpfs chunked decompression kernel heap disclosure |
| CVE-2026-113912 | CoreAudio | MPEG-D DRC downmix matrix coefficient validation (OOB read) |
| CVE-2026-65385 | IOKit | IOHIDEventAppendEvent short-heap OOB write |
| CVE-2026-84636 | SystemConfiguration | SSID/router MAC without entitlement (not in the 27.2 advisory) |
| CVE-2026-86988 | ColorSync | ICC profile probe (`cs.icc`) |

## Running a C twin on the host (macOS)

Fetch the upstream sources first, then:

```sh
cd pocs/cves/CVE-2026-112488
clang -O2 -o cve-2026-112488 CVE-2026-112488.c \
  -framework ImageIO -framework CoreGraphics -framework CoreFoundation
./cve-2026-112488
```

A crash or a refusal is the oracle; the file prints the seed it wrote and the
decode result.

## Running on the iOS 27.0.1 test VM

Build the harness for the device, then install the unsigned IPA into the VM
with `vphone-launchpad-cli` (`apps.install` bypasses installd). The app must be
signed for the guest; see `pocs/scripts/build-device.sh` and the
`vphone-guest-control` skill. Do not run these against a device you do not own.

## Validation

The current 58-module sweep is `logs/run-20261207-161419.jsonl`; all rows are in
[`logs/VALIDATION.md`](logs/VALIDATION.md) and `logs/validation-latest.json`.
Highlights:

- `cg.shading` / `cg.shading.sweep` (CVE-2026-112611) still crash in
  `cg_shading_type5_draw` / `RenderTriangleMesh`.
- `lp.heic.fire` (CVE-2026-112621) crashes in `__bzero` via
  `CGBlt_fillBytes` and `CGContextClearRect`, reached from
  `-[LPAnimatedImageTranscoder encodeNextFrame]`.
- `ave.ntl.fire` (CVE-2026-112705) returns cleanly: `NumberOfTemporalLayers=16463`
  is refused with `-12900`, so this target is not triggerable.
- `sc.dynamicstore` (CVE-2026-84636) reads router MAC, DNS, Bluetooth, and
  hotspot state without an entitlement, but has no Wi-Fi SSID in the VM.

Crash reports are in `logs/crashes/`.

## Scope note

These bugs are fixed in iOS 27.2. The value of the PoCs is verification and
regression testing against 27.0.1, not exploitation of current software.
