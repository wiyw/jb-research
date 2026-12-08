#!/usr/bin/env python3
"""Convert a Zword sweep-export TSV into readable C-like pseudocode."""

import base64
import csv
import sys
from pathlib import Path


def main(argv):
    if not argv:
        print(
            "Usage: zword-tsv-to-c.py <sweep-export.tsv> [output.c] [source-label]",
            file=sys.stderr,
        )
        return 2

    source = Path(argv[0])
    output = Path(argv[1]) if len(argv) > 1 else None
    label = argv[2] if len(argv) > 2 else source.name
    if not source.is_file():
        print(f"error: no such TSV: {source}", file=sys.stderr)
        return 1

    chunks = [f"// Generated from {label} by zword-tsv-to-c.py\n"]
    rows = 0
    with source.open(encoding="utf-8", newline="") as handle:
        for line_number, row in enumerate(csv.reader(handle, delimiter="\t"), 1):
            if not row or all(not cell.strip() for cell in row):
                continue
            if len(row) < 3:
                print(f"warning: {source}:{line_number}: short row", file=sys.stderr)
                continue
            address, status, payload = row[0], row[1], row[2]
            try:
                text = base64.b64decode(payload, validate=True).decode(
                    "utf-8", errors="replace"
                )
            except Exception as exc:
                print(f"warning: {source}:{line_number}: {exc}", file=sys.stderr)
                continue
            chunks.append(f"// {address} ({status})\n{text}\n")
            rows += 1

    data = "\n".join(chunks)
    if output is None:
        sys.stdout.write(data)
    else:
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(data, encoding="utf-8")
        print(f"wrote {rows} function(s) to {output}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
