# External PoC sources

Nothing in this directory is redistributed by this repository. The clones are
gitignored and are fetched locally for research:

```sh
scripts/fetch-pocs.sh
```

The script clones or updates the repositories below into matching
subdirectories. Each project keeps its own license or lack of one; do not
relicense upstream code. See [PROVENANCE.md](PROVENANCE.md) for the Cinder27
record.

| Local directory | Repository | Notes |
| --- | --- | --- |
| `cinder27/` | [git.jbjflab.top/admin/cinder27](https://git.jbjflab.top/admin/cinder27) | No upstream license; CVE and module PoCs |
| `kimi-iosurface-uaf/` | [Kimi-2011/ios27-iosurface-uaf](https://github.com/Kimi-2011/ios27-iosurface-uaf) | IOSurface UAF research and harness notes |
| `rust505-112477/` | [Rust505/CVE-2026-112477](https://github.com/Rust505/CVE-2026-112477) | IOSurface selector-17/18 PoC |
| `israce-probe/` | [sparticle62ops/israce-probe](https://github.com/sparticle62ops/israce-probe) | IOSurface race app |
| `tims-cooked/` | [ramonburf/Tims-Cooked](https://github.com/ramonburf/Tims-Cooked) | Broad iOS 27.0.1 kernel audit |
| `skvlent-ios27/` | [SKVLENT/iOS27-Research-Exploits](https://github.com/SKVLENT/iOS27-Research-Exploits) | Device-tested PoCs |
| `mac-xk-kernel-primitives/` | [Mac-XK/iOS27-Kernel-Primitives](https://github.com/Mac-XK/iOS27-Kernel-Primitives) | AVE/IOSurface/spec/ANE skeletons |
| `7331-27-soon-tm/` | [7331/27-soon-tm](https://github.com/7331/27-soon-tm) | HEVC parameter-set and SPS dimension findings |
| `arch-patch-analysis/` | [Arch087146/iOS-27.0.1-27.2-jailbreak-patch-analysis](https://github.com/Arch087146/iOS-27.0.1-27.2-jailbreak-patch-analysis) | SPTM/TXM/kernel patch analysis |
| `sptm-research/` | [IvanIVGrozny/iOS27.0.1-SPTM-Research](https://github.com/IvanIVGrozny/iOS27.0.1-SPTM-Research) | SPTM TLB-invalidation race-fix analysis |
| `liter8/` | [Xplo8E/Liter8](https://github.com/Xplo8E/Liter8) | Tethered iPhone 11 jailbreak with `tfp0` |
| `machokit/` | [p-x9/MachOKit](https://github.com/p-x9/MachOKit) | Swift Mach-O and dyld-cache parsing library |
| `worse-query/` | [forcequitOS/worse_query](https://github.com/forcequitOS/worse_query) | App Group container sandbox escape; chain step, not KWR |
| `airlift/` | [0xjohnnydev/airlift](https://github.com/0xjohnnydev/airlift) | AirTraffic/AFC sandbox escape; chain step, not KWR |
| `27write/` | [jaycetheog081-ux/27write](https://github.com/jaycetheog081-ux/27write) | CVE-2026-112507 harness; simulated KRW and pipe conversion, no trigger |
| `azozz-ios-research/` | [AzozzALFiras/iOS-Research](https://github.com/AzozzALFiras/iOS-Research) | 27.0.1 research: claimed kread via IOSurface UAF; kwrite still blocked |
| `hotd0g/` | [lostfnm/hotd0g](https://github.com/lostfnm/hotd0g) | Sandbox escape for iOS 15-27.3 RC; not a kernel primitive |

`cinder27-local/` is an ignored legacy working tree kept from the earlier
flattened layout. It is not fetched or updated by `fetch-pocs.sh`.
