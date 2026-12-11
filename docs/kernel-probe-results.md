# Kernel probe results

Summary of the original probes run against the local `test` VM
(`iPhone17,3`, iOS 27.0.1, `24A446`). None has produced controlled kernel
read/write. A clean run is a negative result, not evidence that the underlying
bug is absent.

| Probe | Vector | VM result | Primitive |
| --- | --- | --- | --- |
| [AVE property probe](../pocs/original/ave-property-probe/README.md) | VideoToolbox HEVC properties | `NumberOfTemporalLayers` accepts `1,2,7`; `NumberOfSlices=16` encodes | No crash; no KWR |
| [HEVC parameter-set probe](../pocs/original/hevc-paramset-probe/README.md) | `CMVideoFormatDescriptionCreateFromHEVCParameterSets` | 18,432 duplicated sets accepted; session created | No crash |
| [HEVC SPS decode probe](../pocs/original/hevc-sps-decode-probe/README.md) | Inconsistent SPS dimensions | Six sessions created; decoder callback `0xffffcd93`, no image | No crash |
| [IOSurface race](../pocs/original/iosurface-race/README.md) | Surface churn and teardown | No panic; exit-race children completed | No KWR |
| [IOSurface registration race](../pocs/original/iosurface-register-race/README.md) | Async selector 17 | 200 registrations returned `0` | No panic |
| [IOSurface deregistration probe](../pocs/original/iosurface-dereg-race/README.md) | Async/sync selector 18 | Deregistration returned `0xe00002c2` | No panic |
| [spec revoke race](../pocs/original/spec-revoke-race/README.md) | Pty ioctl versus `revoke()` | 30 seconds, no panic | No KWR |
| [Mach port descriptor](../pocs/original/mach-port-desc/README.md) | Inline port descriptors | 8,192 accepted; 16,384 refused | No panic |
| [CFF2 charstring probe](../pocs/original/font-cff2/README.md) | CoreText CFF2 `blend`/`vsindex` | Blend variants produced no path | No crash |

## KWR assessment

A kernel R/W chain still needs:

1. A kernel address leak.
2. A controlled reclaim or corruption target.
3. A load/store gadget or a data-only path to a privileged field.
4. A plan for PAC/SPTM/`kalloc_type` limits.

The available probes supply at most an unproven UAF lead or a bounded read
model. They do not supply steps 2-4. The strongest observed lead remains the
IOSurface/IOGPUFamily panic described in
[iosurface-uaf-panic.md](iosurface-uaf-panic.md), whose trigger attribution is
still unresolved.

## Next steps

- Build a reclaim strategy around the IOSurface registry object.
- Map the Mach port container fix with Zword and find a user-reachable count
  source.
- Diff the kernel UAF fixes (`112474`, `112516`, `112517`, `84495`) and look for a
  reclaimable object with controllable fields.
- Stop before blind writes: a wrong kernel address only panics the VM.
