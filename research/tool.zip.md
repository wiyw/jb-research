# `tool.zip` — ZIP writer round-trip self-test

- tier 1, probe, in-process
- Summary: Builds an archive of random content with the project's own ZIP writer, unpacks it with libarchive, and compares byte for byte. This is what proves repacking does not quietly corrupt files — the one failure a modification tool must never have.
- Latest result: **completed** after 57 ms (2026-12-08T00:21:20Z) — 64/64 files byte-identical
- Source notes: 64 files of 4 KB random content each, comparing CRC and length.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
