# AGENTS.md

## Scope
- Research/tooling repo for `iPhone17,3` iOS 27.0.1 (`24A446`) vs 27.2 (`24B119`): scripts, docs, firmware checksums, diff reports, and a local analysis workflow. No build or test suite; `scripts/check.sh` (or `make check`) covers repository hygiene.

## Tracked vs local (do not commit)
- Tracked: `README.md`, `AGENTS.md`, `docs/`, `scripts/`, `pocs/original/` (AGPL-3.0 PoCs), `research/` (writeups, automation, logs, incl. `research/logs/crashes/*.ips`), `public-cves.json`, `versions.env`, `Makefile`, `.github/`, `LICENSE`, `THIRD_PARTY_NOTICES.md`.
- Local-only (gitignored): `27.0.1/`, `27.2/`, `analysis/`, `tmp/`, `vphone/`, `ghidra.*`, `.DS_Store`, `__pycache__/`, `*.pyc`, `.zword/` / `**/.zword/` / `*.zword`, and `pocs/external/*/` (fetched third-party repos).
- Cinder27 (under `pocs/external/`) has no upstream license: do not relicense or commit fetched files; do not compile or run it on a device you do not own.

## Source of truth
- `README.md` and `docs/` (zword.md, cutter.md, testing.md, triage-27.0.1-vs-27.2.md) document the workflow; `versions.env` pins the Zword and Cinder27 revisions; `scripts/binaries.txt` is the default dylib set.

## Commands (verified)
- Setup: `scripts/bootstrap.sh [--decompile] [--no-firmware] [--no-analysis]` (or `make setup`)
- Fetch third-party PoC sources: `scripts/fetch-pocs.sh` (`CINDER27_COMMIT=<sha>` pins a revision)
- Firmware: `scripts/fetch-firmware.sh` then `scripts/extract-dylibs.sh`
- Diff: `scripts/regenerate-analysis.sh`
- Whole-set decompile: `scripts/decompile-all.sh`; one binary/function: `scripts/zword-decompile.sh <binary> [-o out] [-f sym] [--list] [--find-function NAME] [--find-string TEXT] [--image IMAGE]`
- Compare builds: `scripts/zword-diff.sh <old> <new> [--changed|--pair NAME]`
- TSV to C: `scripts/zword-tsv-to-c.py <tsv> [out.c]`
- Check: `scripts/check.sh` (or `make check`)

## Zword MCP
- Prefer MCP tools over shell wrappers for CVE triage/diffing `27.0.1` vs `27.2`: `find_function`, `decompile`, `callers`, `caller_args`, `find_string`, `metadata`, `diff_binaries`, `xrefs`.
- `--import-root` is repeatable; `zword-mcp setup` records one root, so use a single repo-wide root or edit the client entry to cover both versions.
- Zword store must be private (0700).

## Gotchas
- A dyld shared cache target requires `--image`; an IPSW target also requires `--image` and is extracted into `27.x/data/` first.
- Extracted dylibs keep their shared-cache addresses.
- `ipsw class-dump` must target the shared cache + image path; class-dumping a standalone extracted Mach-O can fail with `no file data at address`.
- Cutter is optional; `scripts/bootstrap.sh` must not fail when it is absent.
- CI runs on `ubuntu-latest` and must not require Apple Silicon, IPSWs, Zword, or Cutter; keep `scripts/check.sh` portable (shellcheck, JSON/JSONL, relative Markdown links, pocs layout, CJK check).
- Mermaid static fallbacks are generated; edit the `mermaid` block in Markdown, then run `scripts/render-mermaid.sh`; do not hand-edit `docs/diagrams/`.
- Validation sweeps: `LOGDIR=research/logs MACHINE=test bash pocs/external/cinder27/scripts/sweep-device.sh` (machine "test", iOS 27.0.1).
