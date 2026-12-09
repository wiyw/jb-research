# `tool.paths` — Filesystem permission matrix sweep

- tier 1, probe, in-process
- Summary: Tries reading and writing across 30-plus key paths, recording readability, writability, entry count and errno. This is the activity map for the modification tool — it determines how far every panel can go.
- Latest result: **completed** after 21 ms (2026-12-08T00:21:49Z) — 26 readable · 8 writable
- Source notes: The result is also written to a text file in Documents for comparison.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
