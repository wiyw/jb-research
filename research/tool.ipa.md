# `tool.ipa` — IPA surgery self-test (rename / inject / prepare for re-sign)

- tier 1, probe, in-process
- Summary: Builds a minimal IPA on the spot (Info.plist plus a real Mach-O) and runs the full modification flow: unpack → change CFBundleIdentifier → inject LC_LOAD_DYLIB → remove LC_CODE_SIGNATURE → repack with the project's own ZIP writer. The output lands in Documents/Cinder27/IPA and can be signed directly.
- Latest result: **completed** after 94 ms (2026-12-08T00:21:14Z) — IPA surgery pipeline available
- Source notes: This is not a vulnerability, it is proof of the toolchain. It passing means the IPA panel works on your device, not merely on the build machine.

## Reproduce

```sh
cd pocs/external/cinder27
LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
