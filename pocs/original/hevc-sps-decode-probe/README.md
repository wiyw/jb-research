# HEVC SPS decode probe

Encodes one real HEVC frame, patches byte pairs in its SPS at offsets 19-26,
rebuilds format descriptions and decompression sessions, then decodes the
original slice data against the inconsistent SPS.

This is an original local PoC, not Cinder27 code. It is a decoder-mismatch probe,
not a confirmed KWR primitive.

## Build and run

Host compile check:

```sh
clang -O2 -o /tmp/hevc-sps-probe probe.c \
  -framework VideoToolbox -framework CoreMedia -framework CoreVideo \
  -framework CoreFoundation
```

VM:

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 -O2 \
  -o /tmp/hevc-sps-probe-ios probe.c \
  -framework VideoToolbox -framework CoreMedia -framework CoreVideo \
  -framework CoreFoundation
codesign --force --sign - /tmp/hevc-sps-probe-ios
vphone-launchpad-cli guest push test /tmp/hevc-sps-probe-ios \
  /private/var/tmp/hevc-sps-probe --mode 755
```

Then:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/hevc-sps-probe\", [])"}'
```

## Observed result

On the iOS 27.0.1 test VM, six patched SPS variants created both a format
description and a decompression session, with dimensions such as `511x480`,
`639x480`, `640x255`, `640x258`, `640x286`, and `640x510`. `DecodeFrame`
returned `0`, but the output callback reported `0xffffcd93`
(`kVTVideoDecoderMalfunctionErr`) and no image buffer. No panic occurred.

Progress is written and fsynced to
`/private/var/tmp/hevc-sps-decode/progress.txt`.
