# Public PoCs (third-party, flattened from Cinder27)

This directory imports public proof-of-concept code so it can be studied and run
against the local iOS 27.0.1 (`24A446`) test VM. Nothing here is written by this
repository's authors unless a file says so.

## Source note

The PoC code, device harness, automation, logs, seeds, tools, and upstream
reference docs in this directory were imported from **Cinder27** and flattened
from `pocs/cinder27/` into this directory on 2026-12-07; CVE sources and writeups
now live under `pocs/cves/`. The per-CVE and per-module `*.md` writeups and
`INDEX.md` are local to this repository. The upstream index is preserved as
[CINDER27-README.md](CINDER27-README.md); the import record and hashes are in
[PROVENANCE.md](PROVENANCE.md).

## Layout

| Path | Contents |
| --- | --- |
| `cves/CVE-<id>/` | Standalone C trigger, Swift harness source, and seed builder for one CVE |
| `cves/CVE-<id>.md` | Local writeup for that CVE (result, crash, source notes) |
| `<module>/` | Code for a module without a CVE number (tools, probes, baselines) |
| `<module>.md` | Local writeup for that module |
| `Sources/`, `scripts/`, `Resources/`, `Info.plist` | The Cinder27 app harness and build scripts |
| `automation/` | Module list, writeup/coverage generators, external-PoC links |
| `logs/` | Device sweep results, crash reports, `VALIDATION.md`, annotations |
| `docs/`, `tools/` | Upstream Cinder27 reference notes and helper scripts |
| `INDEX.md` | Generated index of all writeups |

`docs/` here is upstream Cinder27 reference material; the repository's own
research docs are in [`../docs/`](../docs/).

## Cinder27

- Source: <https://git.jbjflab.top/admin/cinder27>
- Author/owner: `admin` / `JBJF` (commit author)
- Base commit: `7949c7ce9fab8139e961058d8ddd60b2bae47a09` (2026-10-29)
- Updated snapshot: `fc17f7af7d88add68afd265883956504453e52f8` (2026-10-31)
- Imported: 2026-12-05; updated 2026-12-07
- License: **none declared upstream.** The files are reproduced here verbatim
  with attribution for local security research, at the repository owner's
  request. If you are the author and want them removed or relicensed, open an
  issue and they will be removed.
- Ownership: the imported Cinder27 material is not owned by this repository's
  author. Local additions under `pocs/` (writeups, `INDEX.md`, and
  `automation/`) are part of this repository's AGPL-3.0-licensed contents.

Cinder27 is an iOS 17.0–27.1 vulnerability-verification lab whose primary target
is iOS 27.0.1 / `24A446` (the build in this repo and in the test VM). It ships
34 CVE folders and 11 no-CVE module folders, each with a standalone C trigger
where applicable, a Swift version for the app harness, and (for some) a Python
seed builder. The C twins build against public Apple frameworks and can be run
on a host; the Swift versions run inside the bundled `Cinder27.app` harness on a
device.

## CVEs covered

The generated [`INDEX.md`](INDEX.md) and the per-CVE writeups are authoritative.
The main upstream set:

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

The C files are self-contained. Example:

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
