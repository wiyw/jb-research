# Provenance: Cinder27

| Field | Value |
| --- | --- |
| Upstream | <https://git.jbjflab.top/admin/cinder27> |
| Owner | `admin` |
| Commit author | `JBJF` |
| Commit | `7949c7ce9fab8139e961058d8ddd60b2bae47a09` |
| Commit date | 2026-10-29 20:08:55 +08:00 |
| Commit subject | `v2.0 — 31 C POC twins + harness fixes` |
| Archive | `main.zip` from the Gitea archive endpoint |
| Archive SHA-256 | `ee73dceab27048c3195b0dac65c2f10ca73ae31888af9601c6770cf6d3605c01` |
| Imported | 2026-12-05 |
| Flattened | 2026-12-07: `pocs/cinder27/` removed; contents now at `pocs/`, with CVE sources and writeups moved into `pocs/cves/` |
| Updated snapshot | `fc17f7af7d88add68afd265883956504453e52f8` (2026-10-31 10:52:30 +08:00) |
| Updated archive | `cinder27-main.zip` from the GitHub mirror `LethalLethes/Cinder27` |
| Updated archive SHA-256 | `d52ed7cd9431d1da3e7dc7ba50993ef7b241df6143dcb07b3614559fdbb61ac3` |
| License | none declared upstream |

## What was copied

The whole repository except `.gitignore` and VCS metadata: 34 `CVE-*` folders,
11 no-CVE probe/tool folders, `Sources/`, `scripts/`, `Resources/`,
`Info.plist`, `docs/`, `tools/`, and the English upstream README (the Chinese
README was not carried over). On 2026-12-07 the `pocs/cinder27/` wrapper was
removed and all of it was flattened into `pocs/`; the upstream README is now
`CINDER27-README.md`, and the local writeups were organized under `pocs/cves/`
for CVEs and `pocs/` for module harnesses, with `INDEX.md` generated at
`pocs/INDEX.md`. The 2026-10-31
snapshot added `CVE-2026-112621`, `CVE-2026-112705`, `CVE-2026-84636`, the
`arrivals` catalog (`Catalog4.swift`), `kern.ipc.lifecycle`, `sc.dynamicstore`,
the kernel differential notes under `docs/`, and the `tools/ipsw` helpers.
Local modifications are limited to `Sources/Runners.swift` (CFData ABI for
`CMGetDMVersionLevelFromRPU`), `Sources/Catalog.swift` (`+ colorSync`),
`Sources/ModuleText.swift` (`cs.icc` row), `Sources/L10n.swift` (environment
language override), `Sources/RuntimeText.swift` (English strings for the
arrivals), `pocs/scripts/build-device.sh` (automation build), `pocs/scripts/sweep-device.sh`
(`CINDER27_LANG=en`), and `automation/`. This provenance record, `README.md`,
the writeups, and `INDEX.md` were added by this repo.

## Integrity

To confirm a file still matches upstream at the recorded commit, fetch it from:

```
https://git.jbjflab.top/admin/cinder27/raw/commit/7949c7ce9fab8139e961058d8ddd60b2bae47a09/<path>
```

## Removal

These files are third-party work with no stated license. They are included for
local research with attribution. On the author's request they will be removed.
