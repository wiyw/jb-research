# Testing Cinder27 PoCs on vphone

This is the end-to-end flow after the host has been prepared. The vphone
launchpad itself still needs its manual Host Setup; see
[vphone-setup.md](vphone-setup.md).

Run everything from the repository root. Only test devices you own.

```mermaid
sequenceDiagram
    participant Host as macOS host
    participant LP as vphone-launchpad
    participant Guest as iOS guest
    participant Harness as Cinder27 harness
    participant Logs as research/logs

    Host->>Host: zword-mcp setup
    Host->>LP: setup + Host Setup
    Host->>Guest: vm start
    Host->>Guest: bootstrap.install (roothide)
    Guest->>Guest: Irisin + owngoal-bootstrap-vphone
    Host->>Harness: build + install IPA
    Harness->>Guest: autorun module
    Guest-->>Logs: run JSONL + crash IPS
```
<!-- mermaid-static:start docs-testing-1 -->
<details>
<summary>View static diagram</summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="diagrams/docs-testing-1-dark.svg">
  <img src="diagrams/docs-testing-1.svg" alt="Static diagram for docs/testing.md">
</picture>

</details>
<!-- mermaid-static:end -->

## 1. Fetch sources and firmware

```sh
scripts/setup.sh
```

That installs the tools, registers the Zword MCP server (`zword-mcp setup`),
fetches the Cinder27 PoCs and Apple firmware, extracts the dylibs, and prepares
the analysis. Restart your MCP client after it finishes. To do the steps
separately:

```sh
scripts/fetch-pocs.sh
scripts/bootstrap.sh
```

## 2. Build the device harness

The upstream Cinder27 harness must be fetched first.

```sh
bash pocs/external/cinder27/scripts/build-device.sh          # stock IPA
AUTOMATION=1 bash pocs/external/cinder27/scripts/build-device.sh  # outcome-instrumented IPA
```

Outputs go to `pocs/dist/` (gitignored).

## 3. Prepare the guest and run a sweep

Start the `test` machine first, or let the sweep start it. On first use, install
the guest bootstrap:

```sh
vphone-launchpad-cli guest rpc test bootstrap.install '{"layout":"roothide"}'
vphone-launchpad-cli guest rpc test bootstrap.status
```

Then open Irisin, add the OwnGoal Packages repository
(`https://apt.owngoal.dev/`), and install `owngoal-bootstrap-vphone`.

Run the sweep:

```sh
LOGDIR=research/logs MACHINE=test bash pocs/external/cinder27/scripts/sweep-device.sh
```

The sweep installs the automation IPA, sets the autorun environment, runs each
module, and writes:

- `research/logs/run-<stamp>.jsonl`
- `research/logs/crashes/<module>__<stamp>.ips`
- `research/logs/VALIDATION.md`
- `research/logs/validation-latest.json`

To run one module, make a one-line TSV and pass it as `MODULES`:

```sh
printf 'lp.heic\tCVE-2026-112621\t3\tLinkPresentation\n' > /tmp/one-module.tsv
MODULES=/tmp/one-module.tsv LOGDIR=research/logs MACHINE=test bash pocs/external/cinder27/scripts/sweep-device.sh
```

Fire modules (`lp.heic.fire`, `ave.ntl.fire`) intentionally crash or exercise a
dangerous path. Run them only on a device you own.

## 4. Summarize and map coverage

```sh
python3 research/automation/summarize.py research/logs
python3 research/automation/coverage.py
```

This refreshes `research/logs/VALIDATION.md`, `research/logs/validation-latest.json`,
and `docs/cve-coverage.md`.

## 5. Decompile and inspect

```sh
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO --list
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  --find-string "Unexpected EOF"
scripts/zword-decompile.sh 27.2/extracted_dylibs/ImageIO \
  --callers IIOGetHDRGainMap
```

A dyld cache image works with `--image`:

```sh
scripts/zword-decompile.sh \
  27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  --image ImageIO -f IIOGetHDRGainMap
```

For a visual fallback, install Cutter and open the binary:

```sh
brew install --cask cutter
scripts/open-cutter.sh 27.2/extracted_dylibs/ImageIO
```

## Expected results

The current 58-module validation baseline is
`research/logs/run-20261207-161419.jsonl`: 53 completed, 5 died. The expected
crashing modules are `cg.shading`, `cg.shading.sweep`, `arc.iso`,
`arc.iso.stress`, and `lp.heic.fire`; `ave.ntl.fire` completes with a `-12900`
refusal on this target.

## If something fails

- VM will not boot: [vphone-setup.md](vphone-setup.md) and
  [troubleshooting.md](troubleshooting.md).
- `zword`/store errors: [zword.md](zword.md).
- Missing PoC sources: rerun `scripts/fetch-pocs.sh`.
- Missing dylibs: rerun `scripts/extract-dylibs.sh`.
