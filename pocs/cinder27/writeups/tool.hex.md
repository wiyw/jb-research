# `tool.hex` — HexTool

### `tool.hex` — HexTool

- tier 1, probe, in-process
- Summary: 在随机缓冲里植入已知模式，用十六进制与文本两种写法查找、替换、再查找，确认命中数与偏移都对。
- Latest result: **completed** after 4 ms (2026-12-05T22:38:30Z) — all find/replace assertions passed
- Source notes: 这条守的是「改机工具最不该出错的地方」。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
