# HEVC parameter-set count probe

Based on `7331/27-soon-tm`: `CMVideoFormatDescriptionCreateFromHEVCParameterSets`
accepts an unbounded parameter-set count on iOS 27.0.1.

The probe encodes one real HEVC frame to obtain VPS/SPS/PPS, duplicates them to
counts 3, 6, 24, 96, 384, 1536, 6144 and 18432, builds a format description for
each, and creates a `VTDecompressionSession`.

This is an original local PoC, not Cinder27 code. It is a validation probe, not
a confirmed memory-corruption exploit.

## Run on macOS

```sh
clang -O2 -o /tmp/hevc-paramset-probe probe.c \
  -framework VideoToolbox -framework CoreMedia -framework CoreVideo \
  -framework CoreFoundation
/tmp/hevc-paramset-probe
```

## Run in the vphone guest

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 -O2 \
  -o /tmp/hevc-paramset-probe-ios probe.c \
  -framework VideoToolbox -framework CoreMedia -framework CoreVideo \
  -framework CoreFoundation
codesign --force --sign - /tmp/hevc-paramset-probe-ios
vphone-launchpad-cli guest push test /tmp/hevc-paramset-probe-ios \
  /private/var/tmp/hevc-paramset-probe --mode 755
```

Then run it through vphoned:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/hevc-paramset-probe\", [])"}'
```

## Observed result

On both the macOS host and the iOS 27.0.1 test VM every count through 18,432
was accepted: format-description status `0`, decompression-session status `0`,
dimensions `640x480`, no crash. This confirms the unbounded count acceptance;
it does not establish a memory-safety primitive by itself.
