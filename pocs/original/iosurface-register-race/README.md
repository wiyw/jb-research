# IOSurface registration race probe

An original C implementation of the published IOSurfaceRoot registration recipe:
async selector 17 with a wake port and reference token, concurrent
`IOSurfaceLock`/`IOSurfaceUnlock` pressure, then `IOServiceClose` and surface
release.

This is a local PoC, not Cinder27 code. It is a probe for the IOSurface
registry lifetime issue, not a confirmed exploit.

## Build and run

Host compile check:

```sh
clang -O2 -pthread -o /tmp/iosurface-register-race race.c \
  -framework IOKit -framework CoreFoundation -framework IOSurface
```

VM:

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 -O2 \
  -pthread -o /tmp/iosurface-register-race-ios race.c \
  -framework IOKit -framework CoreFoundation -framework IOSurface
codesign --force --sign - /tmp/iosurface-register-race-ios
vphone-launchpad-cli guest push test /tmp/iosurface-register-race-ios \
  /private/var/tmp/iosurface-register-race --mode 755
```

Then:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/iosurface-register-race\", [\"200\"])"}'
```

## Observed result

On the iOS 27.0.1 test VM, 200 iterations completed with selector-17
registration returning `0` every time. No kernel panic occurred.

Progress is written and fsynced to
`/private/var/tmp/iosurface-reg-race/progress.txt` before each close.
