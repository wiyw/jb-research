# `probe.privset` — harness

### `probe.privset` — —

- tier 3, probe, in-process
- Summary: 这一套漏洞链的最终权限上限，取决于进程自己已经拿到了什么。csops 标志、entitlements、以及沙盒允许的路径集合，三者一起定义了越狱工具能做到的最远处。
- Latest result: **completed** after 19 ms (2026-12-05T22:37:45Z) — privilege surface captured
- Source notes: 路径矩阵里凡是「可写」的目录，就是改机工具真正的活动范围。

## Reproduce

```sh
cd pocs/cinder27
MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh
```
