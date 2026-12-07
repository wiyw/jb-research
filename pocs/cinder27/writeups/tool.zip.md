# `tool.zip` — ZipWriter + libarchive

### `tool.zip` — ZipWriter + libarchive

- tier 1, probe, in-process
- Summary: 用自己写的 ZIP 写入器造一个含随机内容的归档，再用 libarchive 解回来，逐字节比对。这条证明重打包不会悄悄损坏文件 —— 改机工具最怕的就是这个。
- Latest result: **completed** after 53 ms (2026-12-05T22:38:19Z) — 64/64 files byte-identical
- Source notes: 64 个文件，每个 4 KB 随机内容，比对 CRC 与长度。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
