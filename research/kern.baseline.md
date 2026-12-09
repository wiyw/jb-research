# `kern.baseline` — Mach namespace baseline

- tier 3, probe, kernel
- Summary: Reads the bootstrap port and the process's own port namespace to establish the starting point before any race: can ports be listed, and how many names are available.
- Latest result: **completed** after 3 ms (2026-12-08T00:20:26Z) — baseline captured
- Source notes: Every race result has to be read against this baseline.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
