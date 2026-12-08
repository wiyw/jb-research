# Troubleshooting

## Firmware download and checksums

**`shasum: ... No such file or directory`**

The checksum file lists only the IPSW basename, so run it from the directory
that contains the IPSW:

```sh
(cd 27.0.1/data && shasum -a 1 -c ../checksums.txt.sha1)
```

**Checksum mismatch**

Re-download with the build pinned. Do not use `--latest`, which can move to a
different build:

```sh
ipsw download ipsw --device iPhone17,3 --build 24A446 --confirm --output 27.0.1/data
```

**`ipsw download` picks the wrong device/build**

Use both `--device iPhone17,3` and `--build`. Check the candidate URL first:

```sh
ipsw download ipsw --device iPhone17,3 --build 24A446 --urls
```

## Shared cache extraction

**`ipsw dyld extract` says `image ... not found in cache`**

Pass the dyld image name (basename), not the filesystem path:

```sh
# Works
ipsw dyld extract <DSC> libxpc.dylib -o out

# Fails
ipsw dyld extract <DSC> /usr/lib/system/libxpc.dylib -o out
```

For `ipsw class-dump`, the opposite is true: use the shared cache plus the
image path.

**Missing subcaches**

Keep the `dyld_shared_cache_arm64e` file and all `.NN` subcache/atlas/symbols
files in the same directory. Moving only the main file produces read failures.

**Extraction output is tiny or truncated**

The main cache file is small. Most content lives in subcaches; extract from a
complete `--dyld --dyld-arch arm64e` output directory.

## Missing dylibs after a clone

Dylibs are not committed. A fresh clone has no `extracted_dylibs/` until you
generate them:

```sh
scripts/bootstrap.sh --no-decompile
# or, with firmware already downloaded:
scripts/extract-dylibs.sh
```

If only one dylib is missing, re-run `scripts/extract-dylibs.sh`; it pulls the
whole set listed in `scripts/binaries.txt` from the cache.

## Zword

**`zword not found`**

Install Zword and keep `~/.cargo/bin` on `PATH`:

```sh
cargo install --locked --git https://github.com/sai2fast/zword \
  --bin zword --bin zword-mcp
```

See [zword.md](zword.md).

**`store root is not private to this user`**

Use `scripts/zword-decompile.sh`, which sets the store to `0700`, or run
`chmod 700 27.x/.zword`.

**`--image` required or `image ... not found`**

A dyld shared cache target needs `--image`. List image names with:

```sh
zword dyld-cache 27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  images --query ImageIO
```

An IPSW target also needs `--image`.

**An IPSW target fails**

`scripts/zword-decompile.sh` extracts the dyld cache with `ipsw extract --dyld`
into the matching `27.x/data/` first. Ensure `ipsw` is installed and the IPSW is
under `27.0.1/` or `27.2/`, or extract once with `scripts/fetch-firmware.sh`.

**Addresses look wrong or class-dump fails on the extracted Mach-O**

Extracted dylibs keep their shared-cache addresses. Some tools expect a normal
Mach-O base address. Use the shared cache with `ipsw class-dump`:

```sh
ipsw class-dump 27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  /System/Library/Frameworks/CoreGraphics.framework/CoreGraphics
```

**The generated pseudocode will not compile**

Expected. It is Zword pseudocode with reconstructed types. Treat it as a
searchable reference; use Zword queries or the optional Cutter GUI.

## Cutter GUI (optional)

**Cutter is not installed**

`scripts/bootstrap.sh` does not require it. Install only for visual inspection:
`brew install --cask cutter`.

**`No sleigh specification for AARCH64`**

This applies only to the legacy headless Cutter path. Prefer
`scripts/zword-decompile.sh`; if you must use `cutter-decompile.sh`, point
`GHIDRA_SLEIGH` at Cutter's `rz_ghidra_sleigh` directory.

**Cutter's bundled rizin will not run from a shell**

It is hardened and its rpath is relative to the app bundle. The legacy scripts
cache a re-signed copy with an absolute rpath at
`~/.cache/jb-research/cutter-rizin/rizin`. Delete that directory to force it to
be recreated.

**Analysis is very slow**

CoreGraphics and ImageIO are large. Reuse the Zword store for repeat queries and
decompile single functions during investigation. In the Cutter GUI, analyze one
binary at a time.

## ipsw diff

**The diff takes a long time or uses too much disk**

`ipsw diff` caches its database under `~/Library/Caches/ipsw/diffs`. Limit or
disable it:

```sh
ipsw diff old.ipsw new.ipsw --markdown -o out --cache-max-size 2GiB
ipsw diff old.ipsw new.ipsw --markdown -o out --no-cache
```

**Counts do not match a report you generated earlier**

The report is regenerated locally, so it reflects the `ipsw` version and options
you used. Re-run `scripts/regenerate-analysis.sh`, which pins `--fw`, and use
the same build pair.

## vphone

**The launchpad is blocked by macOS**

Use the notarized `vphone-launchpad-<version>-notarized.zip` asset. CI-built
zips are not notarized and are blocked on first open. See
[vphone.md](vphone.md).

**The VM will not boot**

Confirm the host settings were applied in Recovery and that you rebooted:

```sh
csrutil enable --without debug
csrutil allow-research-guests enable
```

Then check the launchpad's Host Setup and the firmware/cloudOS pairing in the
upstream compatibility table.

**Need more diagnostic output**

Use the launchpad's serial/console view. Captured logs are snapshots, not live
logs, and none are tracked in this repository.
