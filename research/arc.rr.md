# `arc.rr` — RockRidge relocation cycle (unfixed sibling)

- tier 3, probe, in-process
- Summary: Upstream fixed the infinite loop caused by a RockRidge relocation cycle in September 2026 (d14de384fcc6) and Apple did not take the commit. The defect is present on both 27.0 and 27.2, making it the only candidate in this project that also holds on current systems.
- Latest result: **completed** after 9 ms (2026-12-08T00:19:21Z) — RockRidge path traversed
- Source notes: Builds a CL entry pointing at its own directory using the same structure as the Joliet seed. If the path is live it hangs, so the run is timed against a threshold.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
