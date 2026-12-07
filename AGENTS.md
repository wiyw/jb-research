# AGENTS.md

## Scope
- Research/tooling repo for `iPhone17,3` iOS 27.0.1 (`24A446`) vs 27.2 (`24B119`): scripts, docs, firmware checksums, diff reports, and a local analysis workflow. No build, test, lint, or CI.

## What is (and is not) tracked
- Tracked: `README.md`, `docs/`, `scripts/`, `pocs/`, `analysis/` (`ipsw diff` text reports), `27.{0.1,2}/checksums.txt.sha1`, `LICENSE`, `.gitignore`, `AGENTS.md`.
- `pocs/cinder27/` is third-party PoC source (no upstream license; see `pocs/README.md` and `pocs/cinder27/PROVENANCE.md`). Do not compile or run it on a device you do not own.
- NOT tracked (gitignored, never commit): `27.*/data/` (IPSWs + dyld caches), `27.*/extracted_dylibs/` (Apple Mach-O binaries), `27.*/decompiled/` (Cutter/rz-ghidra C). These are Apple firmware or derived code and must stay local to avoid redistribution/DMCA issues. `analysis/` is text-only `ipsw diff` output and is tracked.
- A clone intentionally contains no binaries or decompiled code. `scripts/bootstrap.sh` recreates them.

## Source of truth
- `README.md` and `docs/` document the workflow; keep them consistent with `git ls-files`.
- `scripts/binaries.txt` is the default dylib set. `27.{0.1,2}/checksums.txt.sha1` pin IPSWs.

## Commands (verified)
- Local setup: `scripts/bootstrap.sh [--decompile] [--no-firmware] [--no-analysis]`
- Download/verify/extract: `scripts/fetch-firmware.sh` then `scripts/extract-dylibs.sh`
- Diff: `scripts/regenerate-analysis.sh`
- Whole-set decompile: `scripts/decompile-all.sh`
- One binary: `scripts/cutter-decompile.sh <binary> [-o out.c] [-f sym] [--list]`
- GUI: `scripts/open-cutter.sh <binary>`

Underlying commands:
- Download: `ipsw download ipsw --device iPhone17,3 --build 24A446|24B119 --confirm --output 27.0.1|27.2/data`
- Extract cache: `ipsw extract --dyld --dyld-arch arm64e -o 27.x/data 27.x/data/iPhone17,3_<ver>_<build>_Restore.ipsw`
- Extract dylib: `ipsw dyld extract 27.x/data/<build>__iPhone17,3/dyld_shared_cache_arm64e <basename> -o 27.x/extracted_dylibs`
- Verify IPSW: `(cd 27.x/data && shasum -a 1 -c ../checksums.txt.sha1)`
- Diff: `ipsw diff 27.0.1/data/iPhone17,3_27.0.1_24A446_Restore.ipsw 27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw --output analysis/27_0_1_24A446_vs_27_2_24B119 --markdown --fw`
- Decompile: Cutter's rizin + rz-ghidra (`pdg @@F`); orchestrated by `scripts/cutter-decompile.sh`.

## Gotchas
- Cutter's bundled rizin is hardened with a relative rpath. `scripts/lib/common.sh` caches a re-signed copy at `~/.cache/jb-research/cutter-rizin` with an absolute rpath and sets `RZ_LIB_PLUGINS` + `ghidra.sleighhome`. It works without a standalone rizin.
- `pdg @@F` decompiles every analyzed function in one rizin session; use `-f` for a single function on large libraries.
- `ipsw class-dump` must target the shared cache + image path; class-dumping a standalone extracted Mach-O can fail with `no file data at address`.
- Extracted dylibs keep their shared-cache addresses.
- `.gitignore` intentionally ignores `27.*/extracted_dylibs`, `27.*/decompiled`, `27.*/data`, `tmp/`, `vphone/`, `.DS_Store`, and legacy `ghidra.*`. `analysis/` is tracked; do not add binaries or decompiled C to it.
- Older notes may reference Ghidra; the current workflow is Cutter/rizin (`docs/cutter.md`). Ghidra projects are local/legacy only.
