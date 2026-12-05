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

## Cutter and rizin

**`rizin not found` or `pdg` is not a command**

Install Cutter (`brew install --cask cutter`) or a standalone rizin with the
rz-ghidra plugin. The scripts prefer `$RIZIN`, then `rizin` on `PATH`, then the
binary bundled in `Cutter.app`. See [cutter.md](cutter.md).

**`No sleigh specification for AARCH64`**

The rz-ghidra decompiler cannot find its Sleigh specs. When using Cutter's
bundle this is set automatically. For a standalone install, point it at the
plugin's spec directory:

```sh
GHIDRA_SLEIGH=/path/to/rz_ghidra_sleigh \
  scripts/cutter-decompile.sh 27.2/extracted_dylibs/ImageIO -f IIOGetHDRGainMap
```

**Cutter's bundled rizin will not run from a shell**

It is hardened and its rpath is relative to the app bundle. The scripts cache a
re-signed copy with an absolute rpath at
`~/.cache/jb-research/cutter-rizin/rizin`. Delete that directory to force it to
be recreated.

**Import or analysis is very slow**

CoreGraphics and ImageIO are large. Let analysis finish once, then decompile a
single function instead of the whole binary. For the GUI, analyze one binary at
a time.

**Addresses look wrong or class-dump fails on the extracted Mach-O**

Extracted dylibs keep their shared-cache addresses. Some tools expect a normal
Mach-O base address. Use the shared cache with `ipsw class-dump`:

```sh
ipsw class-dump 27.2/data/24B119__iPhone17,3/dyld_shared_cache_arm64e \
  /System/Library/Frameworks/CoreGraphics.framework/CoreGraphics
```

**The generated C will not compile**

Expected. It is rizin/rz-ghidra pseudocode with reconstructed types. Treat it as
searchable reference; use Cutter for analysis.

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
