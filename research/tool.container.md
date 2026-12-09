# `tool.container` — Container read/write normalisation (data container self-test and repair)

- tier 1, probe, in-process
- Summary: Resolves every directory the tooling uses inside the data container, creates it, then actually creates a file, writes, fsyncs, reads back, compares and deletes. The four real reasons container writes failed before are all named here: a URL is not a directory, isWritableFile is a bad probe, container UUIDs change, and Library/Preferences belongs to cfprefsd.
- Latest result: **completed** after 37 ms (2026-12-08T00:21:37Z) — 12/12 directory read/write ok
- Source notes: Leaves container_health.txt behind. The repair actions are idempotent and run again on every launch.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
