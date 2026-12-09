# Mach port-descriptor probe

Sends inline Mach port descriptors with increasing counts to exercise the
kernel's port-array handling. This is the non-OOL counterpart of the blocked
OOL-port probe.

This is an original local PoC, not Cinder27 code.

## Build and run

Host:

```sh
clang -O2 -o /tmp/portdesc portdesc.c
/tmp/portdesc
```

VM:

```sh
xcrun --sdk iphoneos clang -arch arm64e -miphoneos-version-min=17.0 -O2 \
  -o /tmp/portdesc-ios portdesc.c
codesign --force --sign - /tmp/portdesc-ios
vphone-launchpad-cli guest push test /tmp/portdesc-ios \
  /private/var/tmp/portdesc --mode 755
```

Then:

```sh
vphone-launchpad-cli guest rpc test script.eval \
  '{"source":"proc.run(\"/private/var/tmp/portdesc\", [])"}'
```

## Observed result

On the iOS 27.0.1 test VM, messages with up to 8,192 inline port descriptors
were sent and received successfully. A 16,384-descriptor message was refused
with `0x1000000e` (`MACH_SEND_INVALID_TYPE`). No panic or kernel write was
observed.

The OOL-port variant is separately blocked by an `EXC_GUARD`
`DESCRIPTOR_VIOLATION` before `mach_msg` returns.
