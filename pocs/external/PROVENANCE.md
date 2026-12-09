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

The Cinder27 wrapper was removed from version control: the CVE sources, module
sources, app harness, upstream docs/tools, and upstream README are ignored and
must be fetched locally.

The PoC tree is now split into `pocs/original/` for local PoCs and
`pocs/external/` for fetched third-party repositories. The research layer
(writeups, automation, and logs) moved to `research/`.

`scripts/fetch-pocs.sh` clones Cinder27 into `pocs/external/cinder27`, along
with the other public projects listed in `pocs/external/README.md`. A local
working copy may still exist on disk, but it is not part of this repository.

## What remains tracked

The tracked local work is `pocs/README.md`, `pocs/external/README.md`,
`pocs/external/PROVENANCE.md`, the PoCs in `pocs/original/`, and the research
layer in `research/`.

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
