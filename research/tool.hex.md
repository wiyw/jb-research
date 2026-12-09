# `tool.hex` — Hex search and replace self-test

- tier 1, probe, in-process
- Summary: Plants known patterns in a random buffer, then searches, replaces and re-searches using both hex and text notation, confirming the hit counts and offsets.
- Latest result: **completed** after 8 ms (2026-12-08T00:21:31Z) — all find/replace assertions passed
- Source notes: This guards the place a modification tool is least allowed to be wrong.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
