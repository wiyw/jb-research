# `tool.macho` — MachO · MachOInspector

### `tool.macho` — MachO · MachOInspector

- tier 1, probe, in-process
- Summary: 对系统卷上的几个真实二进制跑一遍头解析：架构、类型、平台、最低系统、SDK、加密状态、链接库、rpath。加密状态是这一整套里最有信息量的字段 —— 系统框架 cryptid 为 0，第三方 App 的二进制不是。
- Latest result: **completed** after 13 ms (2026-12-05T22:38:25Z) — parsed 1 binaries
- Source notes: 同时跑我自己写的解析器和 MachOInspector，两个结果应该一致。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
