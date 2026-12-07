# `tool.backup` — BackupPane · ZipWriter · libarchive

### `tool.backup` — BackupPane · ZipWriter · libarchive

- tier 1, probe, in-process
- Summary: 在容器里放一组已知内容的文件，打包成 ZIP，解到另一个目录，逐字节比对，再删掉。这条守的是「备份能不能真的回滚」——上一版写的是自造格式却叫 .tar，解不回来。
- Latest result: **completed** after 17 ms (2026-12-05T22:38:42Z) — 0 consistent / 12 inconsistent
- Source notes: 同时验证解包时 ../ 与符号链接出不了目标目录。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
