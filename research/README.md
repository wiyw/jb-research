# Research layer

This directory holds the local research artifacts that used to live under
`pocs/`, separated from the PoC code:

- `cves/` - per-CVE writeups
- `<module>.md` - per-module writeups
- `INDEX.md` - generated writeup index
- `automation/` - module list, writeup/coverage generators, external-PoC links
- `logs/` - device sweep results, crash reports, validation summaries

Regenerate the writeups and summaries from the repository root:

```sh
python3 research/automation/writeups.py
python3 research/automation/summarize.py research/logs
python3 research/automation/coverage.py
```

Third-party sources are fetched into `pocs/external/`; nothing upstream is
redistributed here. Local additions in this directory are AGPL-3.0.
