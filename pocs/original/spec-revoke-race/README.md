# spec vnode revoke race probe

A local race probe against the `spec_vnops` ioctl/revoke path. The iOS 27.2
kernel adds a revoked-backend gate before dispatching spec ioctls; this probe
tries to race terminal ioctls against repeated `revoke()` calls on a pty slave.

This is an original local PoC, not Cinder27 code, and it is not a confirmed
exploit. A clean run means this workload did not hit the window.

## Run on macOS

```sh
clang -O2 -pthread -o /tmp/spec-revoke-race spec_revoke_race.c
/tmp/spec-revoke-race 10
```

## Run in the vphone guest

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 \
  -O2 -pthread -o /tmp/spec-revoke-race-ios spec_revoke_race.c
codesign --force --sign - /tmp/spec-revoke-race-ios
vphone-launchpad-cli guest push test /tmp/spec-revoke-race-ios \
  /private/var/tmp/spec-revoke-race --mode 755
```

Then run it through vphoned:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/spec-revoke-race\", [\"30\"])"}'
```

## Observed result

A 30-second run on the iOS 27.0.1 test VM completed with no panic:
`ioctl=6406074 revoke=6041712`.
