# Third-party notices

This repository's own contents are licensed under AGPL-3.0 (see `LICENSE`).
The following third-party material is handled separately.

## Cinder27

- Upstream: <https://jbjflab.top> / <https://git.jbjflab.top/admin/cinder27>
- Author/owner: `admin` / `JBJF`
- License: **none declared upstream**
- Status in this repository: **not distributed**.

Cinder27's PoC source, harness, seeds, and upstream documentation are not
committed here. They are fetched locally by `scripts/fetch-pocs.sh` into
gitignored paths for security research. All rights remain with the upstream
author.

The local writeups, `research/INDEX.md`, automation, and device logs are
original additions and are covered by this repository's AGPL-3.0 license.

## Apple firmware and derived artifacts

IPSWs, extracted Apple dylibs, dyld shared caches, and generated decompiled
pseudocode are not distributed in this repository. They are downloaded or
generated locally from Apple firmware obtained by the user, and remain Apple's
property.

## External tools

Zword, Cutter/rizin, `ipsw`, and the vphone-launchpad tooling are separate
projects installed by the user. They are governed by their own licenses.

See `pocs/external/PROVENANCE.md` for the Cinder27 import record.
