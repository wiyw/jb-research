# `tool.paths` — Probe · FileManager

### `tool.paths` — Probe · FileManager

- tier 1, probe, in-process
- Summary: 把 30 多个关键路径逐个试读试写，记录可读/可写/条目数/errno。这是改机工具的活动范围地图 —— 它决定了所有面板能做到哪里为止。
- Latest result: **completed** after 15 ms (2026-12-05T22:38:47Z) — 26 readable · 8 writable
- Source notes: 结果同时会写进 Documents 里一份文本，方便对照。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
