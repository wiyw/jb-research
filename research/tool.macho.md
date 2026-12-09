# `tool.macho` — Mach-O parser self-test

- tier 1, probe, in-process
- Summary: Runs header parsing over several real binaries on the system volume: architecture, type, platform, minimum OS, SDK, encryption state, linked libraries, rpaths. Encryption state is the most informative field in the whole set — system frameworks have cryptid 0, third-party app binaries do not.
- Latest result: **completed** after 9 ms (2026-12-08T00:21:25Z) — parsed 1 binaries
- Source notes: Both the project's own parser and MachOInspector run, and the two results should agree.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
