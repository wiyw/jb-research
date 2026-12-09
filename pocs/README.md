# PoC code

This tree holds PoC code only:

- [`original/`](original/) - original local PoCs written for this repository
  (AGPL-3.0)
- [`external/`](external/) - third-party repositories fetched locally, never
  redistributed; see [external/README.md](external/README.md)

Research notes, CVE writeups, automation, and device logs moved to
[`../research/`](../research/).

Fetch the external sources with:

```sh
scripts/fetch-pocs.sh
```

## Original PoCs

- `original/font-cff2/` - CFF2 `blend`/`vsindex` charstring stress against CoreText
- `original/hevc-paramset-probe/` - HEVC parameter-set count validation
- `original/iosurface-race/` - IOSurface churn and teardown race
- `original/spec-revoke-race/` - pty ioctl versus `revoke()` race
- `original/ave-property-probe/` - VideoToolbox HEVC property sweep and optional frame submit
- `original/mach-port-desc/` - inline Mach port-descriptor message sizes
- `original/iosurface-register-race/` - async IOSurfaceRoot selector-17 registration loop

Apple firmware, extracted dylibs, Zword stores, and external PoC repositories
are gitignored and stay local.
