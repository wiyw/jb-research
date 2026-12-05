# Public PoCs (third-party, vendored)

This directory imports public proof-of-concept code so it can be studied and run
against the local iOS 27.0.1 (`24A446`) test VM. Nothing here is written by this
repository's authors unless a file says so.

## Cinder27

- Source: <https://git.jbjflab.top/admin/cinder27>
- Author/owner: `admin` / `JBJF` (commit author)
- Commit: `7949c7ce9fab8139e961058d8ddd60b2bae47a09` (2026-10-29)
- Imported: 2026-12-05, archive SHA-256
  `ee73dceab27048c3195b0dac65c2f10ca73ae31888af9601c6770cf6d3605c01`
- License: **none declared upstream.** The files are reproduced here verbatim
  with attribution for local security research, at the repository owner's
  request. If you are the author and want them removed or relicensed, open an
  issue and they will be removed.

Cinder27 is an iOS 17.0–27.1 vulnerability-verification lab whose primary target
is iOS 27.0.1 / `24A446` (the build in this repo and in the test VM). It ships
31 per-CVE folders, each with a standalone C trigger, a Swift version for the
app harness, and (for some) a Python seed builder. The C twins build against
public Apple frameworks and can be run on a host; the Swift versions run inside
the bundled `Cinder27.app` harness on a device.

See `cinder27/PROVENANCE.md` for the import record and
`cinder27/README.md` for the upstream index and build instructions.

### CVEs covered (all present in `public-cves.json`)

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
| CVE-2026-112706 | CoreMedia | bytestream XPC cross-sandbox fd acquisition |
| CVE-2026-113907 | CoreAudio | AVHaptic custom audio event format validation (OOB write) |
| CVE-2026-113910 | Compression | decmpfs chunked decompression kernel heap disclosure |
| CVE-2026-113912 | CoreAudio | MPEG-D DRC downmix matrix coefficient validation (OOB read) |
| CVE-2026-65385 | IOKit | IOHIDEventAppendEvent short-heap OOB write |

## Running a C twin on the host (macOS)

The C files are self-contained. Example:

```sh
cd pocs/cinder27/CVE-2026-112488
clang -O2 -o cve-2026-112488 CVE-2026-112488.c \
  -framework ImageIO -framework CoreGraphics -framework CoreFoundation
./cve-2026-112488
```

A crash or a refusal is the oracle; the file prints the seed it wrote and the
decode result.

## Running on the iOS 27.0.1 test VM

Build the harness for the device, then install the unsigned IPA into the VM
with `vphone-launchpad-cli` (`apps.install` bypasses installd). The app must be
signed for the guest; see the upstream `scripts/build-device.sh` and the
`vphone-guest-control` skill. Do not run these against a device you do not own.

## Validation on the local test VM (2026-12-05)

Harness: built from this tree with the Xcode 27.2 iPhoneOS SDK, packaged as an
unsigned IPA, installed with `apps.install`, launched on the vphone machine
`test` (iPhone17,3, iOS 27.0.1 `24A446`, bundle 2.17.1).

| CVE | Module | Result |
| --- | --- | --- |
| CVE-2026-112611 | `cg.shading` (Type-5 shading) | **Crash confirmed.** `EXC_BAD_ACCESS` / `SIGSEGV`, `KERN_INVALID_ADDRESS at 0x3ff000000000001c`, faulting frame `CoreGraphics cg_shading_type5_draw + 1856`, reached via `CGShadingDrawInContextDelegate` → `ripc_DrawShading` → `op_sh` → `CGPDFScannerScan` → `CGContextDrawPDFPage` → `Runners.renderPDF`. The fault address matches the upstream prediction (`0x3ff000000000001c`). |
| CVE-2026-112488 | `iio.tiff.direntry` (TIFF direntry wrap) | Ran, no crash: `allocation path triggered`, `decode survived · frames 0 · size 0×0`. ImageIO refused the truncated TIFF before the conversion loop on this build. |

Crash report (not tracked, contains device-specific data):
`/var/mobile/Library/Logs/CrashReporter/Cinder27-2026-12-05-135518.ips` on the
guest.

## Scope note

These bugs are fixed in iOS 27.2. The value of the PoCs is verification and
regression testing against 27.0.1, not exploitation of current software.
