# CFF2 charstring probe

A Zword diff of `libFontParser.dylib` between iOS 27.0.1 and 27.2 showed changes
in the CFF2 charstring path, including:

- `TType1FontType2CFF2CharStringHandler`
- `TBufferedCharStringStreamingContext::BlendVal`
- `MStreamSnapShotContext::BlendValue`

This directory contains an original, standalone probe for that area. It
generates several minimal CFF2 fonts with `blend`/`vsindex` edge cases and loads
them through CoreText/CoreGraphics.

This is a **probe**, not a confirmed CVE PoC. Each variant now uses a unique
PostScript name so CoreText cannot return a cached descriptor from a different
variant. On the current macOS host and on the iOS 27.0.1 test VM
(`iPhone17,3`, `24A446`), every blend variant was accepted as a font descriptor
but produced no glyph path and did not crash; the `plain` control produced a
normal path. The VM run used a cross-compiled arm64e probe and vphoned's
`script.eval`/`proc.run`.

## Run

```sh
pocs/original/font-cff2/run.sh
```

Requires macOS, `clang`, and `uv`. The first run downloads `fonttools` into
uv's cache. Generated fonts are written to a temporary directory and removed on
exit.
