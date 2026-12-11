#!/usr/bin/env python3
"""Generate minimal CFF2 fonts with charstring variation edge cases."""

import sys
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.misc.psCharStrings import T2CharString
from fontTools.pens.t2CharStringPen import T2CharStringPen

VARIANTS = {
    "plain": [10, 10, "rmoveto", 100, "hlineto"],
    "valid-blend": [10, 5, 1, "blend", 10, "rmoveto", 100, "hlineto"],
    "huge-blend-count": [10, 5, 0x7FFFFFFF, "blend", 10, "rmoveto"],
    "negative-blend-count": [10, 5, -1, "blend", 10, "rmoveto"],
    "zero-blend-count": [10, 5, 0, "blend", 10, "rmoveto"],
    "multi-blend": [10, 5, 20, 7, 2, "blend", 10, "rmoveto"],
    "vsindex-blend": [0, "vsindex", 10, 5, 1, "blend", 10, "rmoveto"],
}


def build(path, program, variable=True, label="probe"):
    builder = FontBuilder(1000, isTTF=False)
    glyphs = [".notdef", "A"]
    builder.setupGlyphOrder(glyphs)
    builder.setupCharacterMap({65: "A"})
    builder.setupHorizontalMetrics({glyph: (500, 0) for glyph in glyphs})
    builder.setupHorizontalHeader(ascent=800, descent=-200)
    ps_name = "Probe-" + label
    builder.setupNameTable(
        {
            "familyName": "Probe " + label,
            "styleName": "Regular",
            "uniqueFontIdentifier": ps_name,
            "fullName": "Probe " + label + " Regular",
            "psName": ps_name,
            "version": "1.0",
        }
    )
    builder.setupOS2(
        sTypoAscender=800,
        sTypoDescender=-200,
        usWinAscent=800,
        usWinDescent=200,
    )
    builder.setupPost()
    if variable:
        builder.setupFvar([("wght", 0, 1000, 1000, "Weight")], [])
    if variable:
        glyph_a = T2CharString(program=program)
    else:
        pen = T2CharStringPen(None, None, CFF2=True)
        pen.moveTo((10, 10))
        pen.lineTo((110, 10))
        pen.lineTo((10, 110))
        pen.closePath()
        glyph_a = pen.getCharString()
    charstrings = {".notdef": T2CharString(program=[]), "A": glyph_a}
    regions = [{"wght": (0, 1, 1)}] if variable else None
    if variable:
        builder.font.recalcBBoxes = False
        builder.font.recalcTimestamp = False
    builder.setupCFF2(charstrings, regions=regions)
    builder.save(path)


def main(argv):
    if len(argv) != 1:
        print("Usage: gen.py <output-dir>", file=sys.stderr)
        return 2
    out = Path(argv[0])
    out.mkdir(parents=True, exist_ok=True)
    for name, program in VARIANTS.items():
        path = out / f"{name}.otf"
        build(path, program, variable=name != "plain", label=name)
        print(path.name)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
