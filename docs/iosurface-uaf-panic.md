# IOSurface UAF panic on the vphone VM

A kernel panic with an `IOSurface`/`IOGPUFamily` backtrace was observed on the
local iOS 27.0.1 (`24A446`) vphone machine while researching a public IOSurface
registry UAF harness. The upstream project later retracted attribution of the
panic to its harness, so this is an open UAF lead, not a reproduced trigger. It
is **not** kernel read/write.

## Source

The harness comes from
[Kimi-2011/ios27-iosurface-uaf](https://github.com/Kimi-2011/ios27-iosurface-uaf)
and is not redistributed here. We adapted its recovered `main.panic.m` into a
headless arm64e binary and ran it through vphoned's `script.eval`/`proc.run`.

## Observed panic

- Guest: `iPhone17,3`, iOS 27.0.1, build `24A446`
- Panic: `Kernel data abort`, CPU 0
- `pc`: `0xfffffe0047ffb844`
- `lr`: `0xfffffe0047ac8d50`
- `far`: `0x000000ff00000107`
- `esr`: `0x0000000096000005`
- Kexts in backtrace: `com.apple.iokit.IOSurface` and
  `com.apple.iokit.IOGPUFamily`

The same harness also completed a full 1,584-case run without panicking, so the
result is timing-dependent in this VM.

The harness also left 27 `EXC_GUARD` `INVALID_NAME` crash reports for its own
process on Mach ports. Those are app-level crashes, not kernel panics. The
upstream notes now say the panic attribution was not established: a second
harness shared the same bundle identifier during the original runs, and no
single-in-process sequence has been shown to plant the stale node. Treat the
panic as correlated evidence that still needs a tighter reproducer.

## What it means

The public research describes a stale `IOSurface` owner pointer being
dereferenced during user-client teardown. The observed crash is consistent with
that path but does not yet prove it. It does not provide:

- controlled reclaim of the freed object
- a kernel address leak
- a read or write primitive
- a bypass for MTE, PAC, or `kalloc_type`

## Mach IPC follow-up

The OOL-port probe from the same research repository was also run. It stopped in
phase A with an `EXC_GUARD` `DESCRIPTOR_VIOLATION` on a Mach port; the VM stayed
up. Variants using `COPY_SEND`, `MAKE_SEND`, physical and virtual copy, and a
send-only task port all hit the same guard before `mach_msg` returned. No kernel
write or panic was observed, so the Mach IPC container path remains blocked in
this environment.

## Next steps

1. Recover the exact crashing case from the harness journal.
2. Repeat with a same-size IOSurface reclaim spray.
3. Look for a controlled pointer or a readable field before the MTE tag check.
4. Stop before any blind kernel write; a wrong address only panics.

See [public-sources.md](public-sources.md) for the other projects reviewed.
