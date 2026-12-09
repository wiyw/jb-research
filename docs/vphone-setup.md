# vphone-cli setup (for other people)

`scripts/setup.sh` installs the host toolchain (macOS + Apple Silicon, Xcode CLT,
Homebrew, `ipsw`, `python@3`, `jq`, `git`), installs Rust/Zword when needed,
registers the Zword MCP server, fetches the pinned firmware and Cinder27 PoCs,
extracts the dylib set, prepares the analysis, and prints the remaining manual
steps. Cutter is optional for visual GUI inspection. It stops on a non-Apple
Silicon host.

The virtual iPhone (`vphone`, repo `Lakr233/vphone-cli`) needs more than the
tools above, and some of it is a human step:

1. Host requirements: Apple Silicon, macOS 15 or newer. The entitled
   `vphone-vm` must be admitted by AMFI. The owner chooses one of two host
   configurations in macOS Recovery: SIP off with `amfi_get_out_of_my_way=1`, or
   SIP on (`--without debug`) plus an allowlist. Both need
   `csrutil allow-research-guests enable` in the same Recovery session.
2. Download `vphone-launchpad-<version>-notarized.zip` from
   <https://github.com/Lakr233/vphone-cli/releases>, unzip, move
   `vphone-launchpad.app` to `/Applications`. First open needs System Settings >
   Privacy & Security > Open Anyway for a non-notarized build.
3. Open once; complete Host Setup (Developer Tools access, helper with admin
   password). Check with `vphone-launchpad-cli status`: `hostReady: true`,
   `helper: ready`, `bundleReady: true`, `defaultBundle` set.
4. Put the CLI on PATH: `mkdir -p ~/.local/bin && ln -sf
   /Applications/vphone-launchpad.app/Contents/MacOS/vphone-launchpad-cli ~/.local/bin/`.
   No `sudo`. The CLI starts Launchpad and waits for
   `~/Library/Application Support/vphone-launchpad/control.sock`.
5. Pick a bundle series: `vphone-launchpad-cli bundle install-release 2.2.3`,
   `bundle list`, `bundle set-default 2.2.3`, `bundle verify 2.2.3`.
6. Create a machine: `vphone-launchpad-cli vm create <name> --bundle 2.2.3`.
7. Start it: `vphone-launchpad-cli vm start <name>`, then wait with
   `vphone-launchpad-cli vm wait-ready <name>` (or use the Horizon `play` MCP
   server for the game side).
8. Register the MCP server your agent uses: `zword-mcp setup`
   (`scripts/setup.sh` runs this), then restart the client.
9. Install the guest bootstrap:
   `vphone-launchpad-cli guest rpc <name> bootstrap.install '{"layout":"roothide"}'`,
   then check `vphone-launchpad-cli guest rpc <name> bootstrap.status`.
10. Open Irisin in the guest, add the OwnGoal Packages repository
    (`https://apt.owngoal.dev/`), and install `owngoal-bootstrap-vphone`.

## Guest-side automation

The Cinder27 PoC app runs inside the guest. Autorun is set through the
launchd RPC (not `launchctl spawn`, which fails):

```sh
vphone-launchpad-cli guest rpc test launchd.setenv '{"name":"Cinder27","key":"CINDER27_AUTOENTER","value":"1"}'
vphone-launchpad-cli guest rpc test launchd.setenv '{"name":"Cinder27","key":"CINDER27_AUTORUN","value":"<module-id>"}'
```

A marker file (`enable-autorun`) in the app container arms the runner; unset
`CINDER27_AUTORUN_EXIT` (the fixed 6 s exit is too short). Kill a hung run with
`vphone-launchpad-cli guest rpc test processes.kill '{"pid":<pid>,"force":true}'`.

`apps.install` takes a local `.ipa` via `guest push`, reads the authoritative
`data_container` from the reply, and deletes the pushed file. `apps.list` is not
reliable for container-installed apps; use
`vphone-launchpad-cli guest rpc test processes.list '{"filter":"Cinder27"}'`.
MD5/SHA of the pushed file is checked. `files.write` caps at 1 MiB.

## Reproducing

```sh
bash pocs/external/cinder27/scripts/build-device.sh        # stock
AUTOMATION=1 bash pocs/external/cinder27/scripts/build-device.sh   # outcome-instrumented
LOGDIR=research/logs bash pocs/external/cinder27/scripts/sweep-device.sh
python3 research/automation/summarize.py research/logs
python3 research/automation/coverage.py
```
