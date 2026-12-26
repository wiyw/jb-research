# Public iOS 27.0.1 sources

Reviewed 2026-12-08. These are third-party repositories and notes consulted
while looking for a kernel read/write path. Inclusion is not endorsement, and
none of their code is redistributed here.

## Examined or tried

| Repository | Focus | Outcome |
| --- | --- | --- |
| [Kimi-2011/ios27-iosurface-uaf](https://github.com/Kimi-2011/ios27-iosurface-uaf) | IOSurface registry UAF research and harness notes | Recovered harness ran on the vphone VM and produced a kernel data abort in `IOSurface`/`IOGPUFamily`; no KWR |
| [Rust505/CVE-2026-112477](https://github.com/Rust505/CVE-2026-112477) | IOSurface selectors 17/18 | On 27.0.1, dereg returned `0xe00002c2` and reinsert `0xe00002c9`; no stale read |
| [sparticle62ops/israce-probe](https://github.com/sparticle62ops/israce-probe) | IOSurface race app | Ran headless; 5,711 cases, no panic |
| [ramonburf/Tims-Cooked](https://github.com/ramonburf/Tims-Cooked) | Broad iOS 27.0.1 kernel audit | No controlled KWR reported; socket-UAF mapping unverified |
| [SKVLENT/iOS27-Research-Exploits](https://github.com/SKVLENT/iOS27-Research-Exploits) | Device-tested PoCs | AVE panic/DoS and CoreGraphics OOB; no KWR |
| [Mac-XK/iOS27-Kernel-Primitives](https://github.com/Mac-XK/iOS27-Kernel-Primitives) | AVE, IOSurface, spec-vnode, ANE skeletons | Spec race ran 60s without panic; AVE service was absent in the VM |
| [7331/27-soon-tm](https://github.com/7331/27-soon-tm) | HEVC parameter-set counts and negative SPS dimensions | Userland validation gaps; session layer rejected the inputs |
| [Arch087146/iOS-27.0.1-27.2-jailbreak-patch-analysis](https://github.com/Arch087146/iOS-27.0.1-27.2-jailbreak-patch-analysis) | SPTM/TXM/kernel patch analysis | Analysis only; no exploit code |
| [IvanIVGrozny/iOS27.0.1-SPTM-Research](https://github.com/IvanIVGrozny/iOS27.0.1-SPTM-Research) | SPTM TLB-invalidation race fix | Useful bypass context; no working exploit |
| [Xplo8E/Liter8](https://github.com/Xplo8E/Liter8) | Tethered iOS 27 jailbreak with `tfp0` | Documents kernel R/W, but through iPhone 11 boot-chain patching; not portable to this VM |
| [p-x9/MachOKit](https://github.com/p-x9/MachOKit) | Swift Mach-O and dyld-cache parser | Useful tooling reference; no kernel primitive |
| [forcequitOS/worse_query](https://github.com/forcequitOS/worse_query) | App Group container sandbox escape | Chain step only; no kernel R/W |
| [0xjohnnydev/airlift](https://github.com/0xjohnnydev/airlift) | AirTraffic/AFC sandbox escape | Chain step only; no kernel R/W |
| [jaycetheog081-ux/27write](https://github.com/jaycetheog081-ux/27write) | CVE-2026-112507 research harness | Simulated KRW and pipe conversion; the real OOB trigger is missing |
| [AzozzALFiras/iOS-Research](https://github.com/AzozzALFiras/iOS-Research) | IOSurface UAF + vm_remap kread research | Claims kread achieved on 27.0.1; kwrite still blocked; not independently reproduced here |
| [lostfnm/hotd0g](https://github.com/lostfnm/hotd0g) | Bookmark-resolution sandbox escape | Gains mobile containers/media/library; not kernel R/W or root |

## Referenced but not run locally

| Repository | Why it was referenced |
| --- | --- |
| [MchinaMd57764/AVETemporalPoC-CVE-2026-112705](https://github.com/MchinaMd57764/AVETemporalPoC-CVE-2026-112705) | Public AVE panic reproduction |
| [Lak453/CVE-2026-112705-poc](https://github.com/Lak453/CVE-2026-112705-poc) | Second AVE reproducer |
| [Frollir/avetemporalpoc-cve-2026-112705](https://github.com/Frollir/avetemporalpoc-cve-2026-112705) | AVE temporal-layer reproduction |
| [Ping-2o/panicIDK](https://github.com/Ping-2o/panicIDK) | AVE kernel-write primitive campaign notes |
| [Ping-2o/CVE-2026-112611-cg-shading](https://github.com/Ping-2o/CVE-2026-112611-cg-shading) | CoreGraphics Type-5 shading PoC |
| [Xplo8E/CVE-2026-112621-oob-write-poc](https://github.com/Xplo8E/CVE-2026-112621-oob-write-poc) | HEIC/LinkPresentation OOB write PoC |
| [MchinaMd57764/CVE-2026-112706-CoreMedia-fd-leak](https://github.com/MchinaMd57764/CVE-2026-112706-CoreMedia-fd-leak) | CoreMedia XPC fd-acquisition PoC |
| [speedyfriend433/CVE-2026-84636-PoC](https://github.com/speedyfriend433/CVE-2026-84636-PoC) | SystemConfiguration SSID/router-MAC PoC |
| [remontsuri/ios27-surface-audit](https://github.com/remontsuri/ios27-surface-audit) | iOS 27.0.1 attack-surface audit on an owned iPhone 14 |
| [flyingsquirrel0419/ios27-surface-audit](https://github.com/flyingsquirrel0419/ios27-surface-audit) | Audit that debunks the 112477 R/W claim |
| [AzozzALFiras/iOS-Research](https://github.com/AzozzALFiras/iOS-Research) | Status notes: UAF triggers, reclaim fails |
| [3j27/jsToWasm-CVE-2026-86974-partial-register-control](https://github.com/3j27/jsToWasm-CVE-2026-86974-partial-register-control) | WebKit JSC register-control research |
| [Neural-type/kexproofv4](https://github.com/Neural-type/kexproofv4) | iOS 27.0.1 CVE re-audit rig |
| [Neural-type/kexproofv5](https://github.com/Neural-type/kexproofv5) | Surface audit and boundary telemetry rig |
| [iMaxTomas/ios27-jb-tracker](https://github.com/iMaxTomas/ios27-jb-tracker) | iOS 27.0.1 jailbreak claim tracker |
| [PalanBanana/ios27-a17pro-jailbreak-tracker](https://github.com/PalanBanana/ios27-a17pro-jailbreak-tracker) | A17 Pro compatibility tracker |
| [lorepelle13/TweakLab](https://github.com/lorepelle13/TweakLab) | MobileGestalt editor with partial sandbox escape |
| [LuckyLivio/iOS27-Security-Research](https://github.com/LuckyLivio/iOS27-Security-Research) | iOS 27 security research notes |
| [SpiwalObsessed/iOS-AI-PoC-Collection](https://github.com/SpiwalObsessed/iOS-AI-PoC-Collection) | IPSW-diff reports and PoC scaffolding |
| [reyyanbereka2010-dotcom/sptm-dart-diff](https://github.com/reyyanbereka2010-dotcom/sptm-dart-diff) | SPTM/DART diff analysis |
| [Guigui357/ios27-exploit](https://github.com/Guigui357/ios27-exploit) | Swift shellcode executor with JIT entitlements; not a kernel primitive |
| [0xjohnnydev/ios-research-tracker](https://github.com/0xjohnnydev/ios-research-tracker) | Curated iOS jailbreak/PoC tracker used to discover leads |
| [staturnzz/momentarius](https://github.com/staturnzz/momentarius) | A12/A13 PPL bypass; not applicable to the A19 target |

## Notes

- The only documented working kernel R/W path found was Liter8's `tfp0`, which
  relies on patching boot artifacts on an owned iPhone 11, not on a runtime
  vulnerability chain.
- No examined public source produced controlled KWR on
  `iPhone17,3` / iOS 27.0.1 (`24A446`).
