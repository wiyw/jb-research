# `sbx.toctou` — libsystem_sandbox · sandbox_extension_issue_file

### `sbx.toctou` — libsystem_sandbox · sandbox_extension_issue_file

- tier 1, OOB read, in-process
- Latest result: **completed** after 34 ms (2026-12-05T22:38:08Z) — no sandbox on this platform — no evidence

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
