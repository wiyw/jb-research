# `tool.container` — Container · ensureAll / probe / repair / normalize

### `tool.container` — Container · ensureAll / probe / repair / normalize

- tier 1, probe, in-process
- Summary: 把数据容器里每一个工具会用到的目录逐个解析、创建、然后真的建文件写一遍、fsync、读回、比对、删除。之前「容器内读写失败」的四个真实原因都在这里被点名：目录只是 URL 不是目录、isWritableFile 是坏探针、容器 UUID 会变、Library/Preferences 归 cfprefsd。
- Latest result: **completed** after 28 ms (2026-12-05T22:38:36Z) — 12/12 directory read/write ok
- Source notes: 跑完会留下 container_health.txt。修复动作是幂等的，每次启动都会再跑一遍。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
