# Provenance: Cinder27

| Field | Value |
| --- | --- |
| Upstream site | <https://jbjflab.top> |
| Git source | <https://git.jbjflab.top/admin/cinder27> |
| Owner | `admin` |
| Commit author | `JBJF` |
| Base commit | `7949c7ce9fab8139e961058d8ddd60b2bae47a09` (2026-10-29 20:08:55 +08:00) |
| Base commit subject | `v2.0 — 31 C POC twins + harness fixes` |
| Updated snapshot | `fc17f7af7d88add68afd265883956504453e52f8` (2026-10-31 10:52:30 +08:00) |
| License | none declared upstream |
| Distribution | **Not redistributed.** Fetch locally with `scripts/fetch-pocs.sh` |

## Version-control status

On 2026-12-07 the `pocs/cinder27/` wrapper was removed and its contents were
flattened into `pocs/`. On 2026-12-08 the upstream Cinder27 source was removed
from version control: the CVE sources, module sources, app harness, upstream
docs/tools, and upstream README are now ignored and must be fetched locally.

The fetch script clones the upstream repository into `pocs/.cinder27-src` and
copies the upstream files back into the ignored paths. A local working copy may
still exist on disk, but it is not part of this repository.

## What remains tracked

The tracked Cinder27 research layer is local work: `pocs/README.md`,
`pocs/PROVENANCE.md`, `pocs/INDEX.md`, the per-CVE and per-module writeups,
`pocs/automation/`, `pocs/logs/`, and `scripts/fetch-pocs.sh`.

These local additions are licensed under this repository's AGPL-3.0 terms. The
fetched upstream material is not owned by this repository's author and is not
covered by that license.

## Integrity

For a fetched file, compare it with the upstream commit:

```
https://git.jbjflab.top/admin/cinder27/raw/commit/7949c7ce9fab8139e961058d8ddd60b2bae47a09/<path>
```

Pin a fetch with `CINDER27_COMMIT=<sha> scripts/fetch-pocs.sh`.

## Attribution and removal

Cinder27 is third-party work with no stated license. It is fetched for local
security research with attribution to its author. On the author's request, the
upstream material can be removed from local working copies.
