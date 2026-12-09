# `tool.backup` — Backup and restore round-trip self-test

- tier 1, probe, in-process
- Summary: Places a set of known-content files in the container, packs them into a ZIP, extracts to another directory, compares byte for byte, then removes them. This guards whether a backup can actually be restored — the previous version wrote a homegrown format under a .tar name and could not be read back.
- Latest result: **completed** after 28 ms (2026-12-08T00:21:43Z) — 0 consistent / 12 inconsistent
- Source notes: Also verifies that ../ and symlinks cannot escape the destination during extraction.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
