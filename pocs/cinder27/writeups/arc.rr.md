# `arc.rr` — libarchive · RockRidge CL/PL

### `arc.rr` — libarchive · RockRidge CL/PL

- tier 3, probe, in-process
- Summary: 上游已于 2026 年 9 月修复 RockRidge 重定位环导致的无限循环（d14de384fcc6），Apple 未取该提交。该缺陷在 27.0 与 27.2 上均存在，是本工程中唯一一条对当前系统同样成立的候选。
- Latest result: **completed** after 6 ms (2026-12-05T22:36:23Z) — RockRidge path traversed
- Source notes: 以 Joliet 种子的同级结构构造 CL 指向自身的目录项。该路径一旦成立即会挂起，故测量耗时并设阈值判断。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
