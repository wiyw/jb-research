#!/usr/bin/env python3
"""Check relative Markdown links, allowing gitignored fetch-only targets."""

import os
import re
import subprocess
import sys
from pathlib import Path


def is_ignored(path):
    try:
        relative = os.path.relpath(path, Path.cwd())
    except ValueError:
        return False
    if relative.startswith(".."):
        return False
    result = subprocess.run(
        ["git", "check-ignore", "-q", "--", relative],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    return result.returncode == 0


def visible_markdown(text):
    lines = []
    in_fence = False
    for line in text.splitlines():
        if line.lstrip().startswith("```"):
            in_fence = not in_fence
            continue
        if not in_fence:
            lines.append(line)
    text = "\n".join(lines)
    return re.sub(r"`[^`]*`", "", text)


LINK = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
HTML_LINK = re.compile(r'(?:src|srcset)="([^"]+)"')


def main(paths):
    broken = []
    for name in paths:
        source = Path(name)
        if not source.is_file():
            continue
        text = visible_markdown(source.read_text(encoding="utf-8"))
        targets = [match.group(1) for match in LINK.finditer(text)]
        targets += [
            part.strip().split()[0]
            for match in HTML_LINK.finditer(text)
            for part in match.group(1).split(",")
            if part.strip()
        ]
        for raw in targets:
            raw = raw.strip()
            if raw.startswith("<") and raw.endswith(">"):
                raw = raw[1:-1]
            if not raw or raw.startswith(
                ("#", "http://", "https://", "mailto:", "tel:", "data:")
            ):
                continue
            target = raw.split("#", 1)[0].strip()
            if not target or target.startswith("/"):
                continue
            destination = (source.parent / target).resolve()
            if destination.exists() or is_ignored(destination):
                continue
            broken.append(f"{source}: {raw}")
    if broken:
        print("broken relative links:", file=sys.stderr)
        print("\n".join(broken), file=sys.stderr)
        return 1
    print(f"checked relative links in {len(paths)} file(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
