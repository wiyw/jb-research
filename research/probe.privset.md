# `probe.privset` — This process's privilege surface

- tier 3, probe, in-process
- Summary: The final privilege ceiling of this whole chain depends on what the process already holds. The csops flags, the entitlements, and the set of paths the sandbox permits together define the furthest point a modification tool can reach.
- Latest result: **completed** after 12 ms (2026-12-08T00:20:44Z) — privilege surface captured
- Source notes: Every directory in the path matrix that reads "writable" is the tool's real working range.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
