# IOSurface deregistration probe

Exercises the IOSurfaceRoot deregistration path (selector 18) after async
selector-17 registration, while IOSurface lock/unlock threads run.

This is an original local PoC, not Cinder27 code. It is a probe, not a confirmed
exploit.

## Build and run

Host compile check:

```sh
clang -O2 -pthread -o /tmp/iosurface-dereg-race race.c \
  -framework IOKit -framework CoreFoundation -framework IOSurface
```

VM:

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 -O2 \
  -pthread -o /tmp/iosurface-dereg-race-ios race.c \
  -framework IOKit -framework CoreFoundation -framework IOSurface
codesign --force --sign - /tmp/iosurface-dereg-race-ios
vphone-launchpad-cli guest push test /tmp/iosurface-dereg-race-ios \
  /private/var/tmp/iosurface-dereg-race --mode 755
```

Then:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/iosurface-dereg-race\", [\"200\"])"}'
```

## Observed result

On the iOS 27.0.1 test VM, all 200 iterations showed:

- selector 17 registration: `0`
- selector 18 async deregistration: `0xe00002c2`
- selector 18 sync deregistration: `0xe00002c2`
- selector 17 re-registration: `0`

A shape sweep also returned `0xe00002c2` for every combination tried: sync and
async, reference count 0 or 1, scalar count 0-2, and struct input sizes 0-32.
This suggests selector 18 is not reachable from this user client, rather than
the PoC merely using the wrong input shape.

No panic occurred. Progress is written to
`/private/var/tmp/iosurface-dereg-race/progress.txt`.
