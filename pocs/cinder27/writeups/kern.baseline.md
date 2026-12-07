# `kern.baseline` — XNU · mach_port

### `kern.baseline` — XNU · mach_port

- tier 3, probe, kernel
- Summary: 读取 bootstrap 端口与自身端口命名空间，确认竞态前的起点：能不能列出端口、能拿到多少个名字。
- Latest result: **completed** after 3 ms (2026-12-05T22:37:25Z) — baseline captured
- Source notes: 任何一次竞态结果都要和这个基线一起看。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
