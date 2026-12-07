# `tool.ipa` — IPASurgeon · MachO · ZipWriter

### `tool.ipa` — IPASurgeon · MachO · ZipWriter

- tier 1, probe, in-process
- Summary: 现场造一个最小 IPA（Info.plist + 一个真的 Mach-O），跑完整的改机流程：解包 → 改 CFBundleIdentifier → 注入 LC_LOAD_DYLIB → 去掉 LC_CODE_SIGNATURE → 用自己写的 ZIP 写入器重新打包。产出留在 Documents/Cinder27/IPA，可以直接拿去签名。
- Latest result: **completed** after 99 ms (2026-12-05T22:38:13Z) — IPA surgery pipeline available
- Source notes: 这条不是漏洞，是工具链的证明。它跑通说明 IPA 面板在你的设备上能用，而不是只在构建机上能用。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
