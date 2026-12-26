# AVE property probe

Sweeps VideoToolbox HEVC encoder properties on the iOS 27.0.1 test VM, including
the AVE fields named in the iOS 27.2 advisory.

The default mode sets each property to `0, 1, 2, 7, 8, 16, 64, 256, 65535, -1`
on a fresh compression session and prints the status and readback. `--props FILE`
sweeps one property name per line from a file. `--fire` sets one property and
submits four frames.

This is an original local PoC, not Cinder27 code.

## Build and run

Host:

```sh
clang -O2 -o /tmp/ave-property-probe probe.c \
  -framework VideoToolbox -framework CoreMedia -framework CoreVideo \
  -framework CoreFoundation
/tmp/ave-property-probe
```

VM:

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 -O2 \
  -o /tmp/ave-property-probe-ios probe.c \
  -framework VideoToolbox -framework CoreMedia -framework CoreVideo \
  -framework CoreFoundation
codesign --force --sign - /tmp/ave-property-probe-ios
vphone-launchpad-cli guest push test /tmp/ave-property-probe-ios \
  /private/var/tmp/ave-property-probe --mode 755
```

Then:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/ave-property-probe\", [])"}'

vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/ave-property-probe\", [\"--fire\",\"NumberOfSlices\",\"16\"])"}'
```

## Observed result

On the VM, `NumberOfTemporalLayers` accepted `1, 2, 7` and refused `0` and
`>= 8`. `NumberOfSlices` accepted `1, 2, 7, 8, 16`. Firing
`NumberOfSlices=16` with four encoded frames completed without a crash.

An AV1 compression session is refused by this VM (`0xffffcd94`), so the
AV1-specific MCTF fields cannot be reached through the encoder property path.
Pre-enabling `EnableMCTF` did not make `MCTFStrengthLevel`,
`MCTFStrengthLevelNum`, or the other MCTF fields accepted.
