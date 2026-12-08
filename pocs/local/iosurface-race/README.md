# IOSurface race probe

A best-effort race harness for the IOSurface user-client surface area that
changed between iOS 27.0.1 and 27.2 (`CVE-2026-112477` is the advisory entry).

The probe runs concurrent threads that create and release surfaces, lock and
unlock a shared surface, and churn properties and purgeable state. It is an
original local PoC, not Cinder27 code.

This is not a confirmed exploit. A clean run only means this workload did not
hit the race; a kernel panic or crash is the interesting signal.

A 10-second run on the iOS 27.0.1 test VM completed without a panic:
`create=300485 lock=1869944 property=255013`.

The `exit` mode races user-client teardown by forking children that start
workers and then `_exit` while the threads are active. On the VM, 5- and
15-second runs completed 1,214 and 3,829 child processes without a panic.

## Build and run on macOS

```sh
clang -O2 -pthread -o /tmp/iosurface-race race.c \
  -framework IOSurface -framework CoreFoundation
/tmp/iosurface-race 10
```

## Build and run in the vphone guest

With the guest running and the bootstrap installed:

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 \
  -O2 -pthread -o /tmp/iosurface-race-ios race.c \
  -framework IOSurface -framework CoreFoundation
codesign --force --sign - /tmp/iosurface-race-ios
vphone-launchpad-cli guest push test /tmp/iosurface-race-ios /private/var/tmp/iosurface-race --mode 755
```

Then run it through vphoned:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/iosurface-race\", [\"15\"])"}'
```

Use only a device you own. A successful race may panic the guest.
