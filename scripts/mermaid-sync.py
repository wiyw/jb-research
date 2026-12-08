#!/usr/bin/env python3
"""Extract Mermaid blocks and maintain their static SVG fallbacks."""

import os
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "diagrams"
MARKER_START = "<!-- mermaid-static:start {} -->"
MARKER_END = "<!-- mermaid-static:end -->"
MARKER_RE = re.compile(
    r"(?ms)^<!-- mermaid-static:start .*?^<!-- mermaid-static:end -->\n?"
)


def tracked_markdown():
    raw = subprocess.check_output(["git", "ls-files", "-z", "--", "*.md"], cwd=ROOT)
    return [ROOT / item.decode() for item in raw.split(b"\0") if item]


def slug(path):
    relative = path.relative_to(ROOT).with_suffix("")
    text = re.sub(r"[^a-z0-9]+", "-", str(relative).lower())
    return text.strip("-")


def details_block(source, svg):
    dark = svg.with_name(svg.stem + "-dark.svg")
    return [
        MARKER_START.format(svg.stem),
        "<details>",
        "<summary>View static diagram</summary>",
        "",
        "<picture>",
        f'  <source media="(prefers-color-scheme: dark)" srcset="{dark.as_posix()}">',
        f'  <img src="{svg.as_posix()}" alt="Static diagram for {source.relative_to(ROOT).as_posix()}">',
        "</picture>",
        "",
        "</details>",
        MARKER_END,
    ]


def write_if_changed(path, text):
    if path.exists() and path.read_text(encoding="utf-8") == text:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def process(path, used):
    original = path.read_text(encoding="utf-8")
    had_marker = bool(MARKER_RE.search(original))
    text = MARKER_RE.sub("", original)
    lines = text.splitlines()
    output = []
    index = 0
    count = 0

    while index < len(lines):
        if lines[index].strip() != "```mermaid":
            output.append(lines[index])
            index += 1
            continue

        start = index
        index += 1
        block = []
        while index < len(lines) and not lines[index].lstrip().startswith("```"):
            block.append(lines[index])
            index += 1
        if index >= len(lines):
            raise SystemExit(f"{path}: unterminated Mermaid block")

        count += 1
        stem = f"{slug(path)}-{count}"
        used.add(stem)
        write_if_changed(OUT / f"{stem}.mmd", "\n".join(block).strip() + "\n")
        output.extend(lines[start:index + 1])
        svg = Path(os.path.relpath(OUT / f"{stem}.svg", path.parent))
        output.extend(details_block(path, svg))
        index += 1

    if count == 0 and not had_marker:
        return
    updated = "\n".join(output) + "\n"
    write_if_changed(path, updated)


def remove_stale(used):
    if not OUT.exists():
        return
    for path in OUT.iterdir():
        if not path.is_file():
            continue
        if path.name.endswith("-dark.svg"):
            stem = path.name[: -len("-dark.svg")]
        else:
            stem = path.stem
        if stem not in used:
            path.unlink()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    used = set()
    for path in tracked_markdown():
        if path.is_file():
            process(path, used)
    remove_stale(used)
    print(f"synced {len(used)} Mermaid source(s) into {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
