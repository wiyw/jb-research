# AGENTS.md

## Scope
- Research/tooling repo for `iPhone17,3` iOS 27.0.1 (`24A446`) vs 27.2 (`24B119`): scripts, docs, firmware checksums, diff reports, and a local analysis workflow. No build or test suite; `scripts/check.sh` and a lightweight GitHub Actions lint workflow cover repository hygiene.

## What is (and is not) tracked
- Tracked: `README.md`, `AGENTS.md`, `docs/`, `scripts/`, `pocs/` (original PoCs and fetch metadata), `research/` (writeups, automation, logs), `LICENSE`, `THIRD_PARTY_NOTICES.md`, `Makefile`, `versions.env`, `.github/`, `.gitignore`.
- `pocs/` contains PoC code only: `pocs/original/` (this repository's AGPL-3.0 PoCs) and `pocs/external/` (third-party repositories fetched locally). The Cinder27 research layer (writeups, `INDEX.md`, automation, logs) lives in `research/`. Upstream Cinder27 source is not redistributed; fetch it with `scripts/fetch-pocs.sh` (no upstream license; see `pocs/README.md` and `pocs/external/PROVENANCE.md`). Do not compile or run it on a device you do not own.
- NOT tracked (gitignored, never commit): `27.*/data/` (IPSWs + dyld caches), `27.*/extracted_dylibs/` (Apple Mach-O binaries), `27.*/decompiled/` (Zword pseudocode exports), `27.*/.zword/` and `**/.zword/` (Zword stores), and `analysis/` (text-only `ipsw diff` reports). These are Apple firmware, derived code, or local analysis state and must stay local to avoid redistribution/DMCA issues.
- Fetched repositories under `pocs/external/*/` (Cinder27 and the other public research projects) are gitignored and must never be committed; restore them with `scripts/fetch-pocs.sh`.
- A clone intentionally contains no binaries or decompiled code. `scripts/bootstrap.sh` recreates them.

## Source of truth
- `README.md` and `docs/` document the workflow; keep them consistent with `git ls-files`.
- `scripts/binaries.txt` is the default dylib set. `versions.env` pins the Zword and Cinder27 revisions; firmware builds are pinned in `scripts/fetch-firmware.sh`.
- `docs/zword.md` documents the primary decompilation workflow; `docs/cutter.md` covers the optional Cutter GUI; `docs/testing.md` covers the device test flow.

## Commands (verified)
- Local setup: `scripts/bootstrap.sh [--decompile] [--no-firmware] [--no-analysis]`
- Fetch third-party PoC sources: `scripts/fetch-pocs.sh` (`CINDER27_COMMIT=<sha>` pins a revision)
- Download/verify/extract: `scripts/fetch-firmware.sh` then `scripts/extract-dylibs.sh`
- Diff: `scripts/regenerate-analysis.sh`
- Whole-set decompile: `scripts/decompile-all.sh` (Zword)
- One binary/function: `scripts/zword-decompile.sh <binary> [-o out] [-f sym] [--list] [--find-function NAME] [--find-string TEXT] [--image IMAGE]`
- Compare builds: `scripts/zword-diff.sh <old> <new> [--changed|--pair NAME]`
- Convert a sweep TSV: `scripts/zword-tsv-to-c.py <tsv> [out.c]`
- GUI fallback: `scripts/open-cutter.sh <binary>`
- Repo checks: `scripts/check.sh` (or `make check`)

Underlying commands:
- Download: `ipsw download ipsw --device iPhone17,3 --build 24A446|24B119 --confirm --output 27.0.1|27.2/data`
- Extract cache: `ipsw extract --dyld --dyld-arch arm64e -o 27.x/data 27.x/data/iPhone17,3_<ver>_<build>_Restore.ipsw`
- Extract dylib: `ipsw dyld extract 27.x/data/<build>__iPhone17,3/dyld_shared_cache_arm64e <basename> -o 27.x/extracted_dylibs`
- Diff: `ipsw diff 27.0.1/data/iPhone17,3_27.0.1_24A446_Restore.ipsw 27.2/data/iPhone17,3_27.2_24B119_Restore.ipsw --output analysis/27_0_1_24A446_vs_27_2_24B119 --markdown --fw`
- Decompile: `zword decompile <target> <func> --text --store 27.x/.zword`; whole binary: `zword sweep-export <target> --output <out> --store 27.x/.zword`; orchestrated by `scripts/zword-decompile.sh`.
- MCP: `zword-mcp --store .zword --import-root 27.0.1 --import-root 27.2` (or one root covering both).

## Zword MCP
- Prefer the MCP tools over shell wrappers when triaging CVEs or diffing `27.0.1` vs `27.2`: `find_function`, `decompile`, `callers`, `caller_args`, `find_string`, `metadata`, `diff_binaries`, and `xrefs`.
- Point `--import-root` at the version trees so the agent can query both extracted dylibs and raw IPSW/dyld caches directly. `--import-root` is repeatable; `zword-mcp setup` records one root, so use a single repo-wide root or edit the client entry to add both `27.0.1` and `27.2`.
- Keep stores private and per-version when isolating analysis; `.zword/` is gitignored.

## Gotchas
- Zword requires a private store directory (0700); `scripts/zword-decompile.sh` enforces this.
- A dyld shared cache target requires `--image`; an IPSW target also requires `--image` and is extracted into `27.x/data/` first.
- Cutter is optional and GUI-only in the primary workflow. `scripts/bootstrap.sh` must not fail when Cutter is absent.
- If using the legacy Cutter headless path, its bundled rizin is hardened with a relative rpath. `scripts/lib/common.sh` caches a re-signed copy at `~/.cache/jb-research/cutter-rizin` with an absolute rpath and sets `RZ_LIB_PLUGINS` + `ghidra.sleighhome`.
- `ipsw class-dump` must target the shared cache + image path; class-dumping a standalone extracted Mach-O can fail with `no file data at address`.
- Extracted dylibs keep their shared-cache addresses.
- `.gitignore` intentionally ignores `27.0.1/`, `27.2/`, `**/.zword/`, the fetched Cinder27 paths under `pocs/`, `analysis/`, `tmp/`, `vphone/`, `.DS_Store`, and legacy `ghidra.*`. Keep generated analysis local; do not add binaries or decompiled C to `docs/`.
- Cinder27 has no upstream license. Do not relicense fetched upstream files; only local additions under `pocs/` are AGPL-3.0.
- CI runs on `ubuntu-latest` and must not require Apple Silicon, IPSWs, Zword, or Cutter. Keep `scripts/check.sh` portable; CI uses `shellcheck scripts/*.sh` and validates `public-cves.json`, `research/automation/external-pocs.json`, and relative Markdown links.
- Older notes may reference Ghidra or a Cutter-first workflow; the current primary workflow is Zword (`docs/zword.md`), with Cutter only for visual inspection.
- Mermaid static fallbacks are generated. Edit the `mermaid` block in Markdown, then run `scripts/render-mermaid.sh`; do not hand-edit `docs/diagrams/` or the `<details>` marker blocks.
