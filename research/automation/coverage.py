#!/usr/bin/env python3
"""Map the iOS 27.2 advisory CVE list against the tested module list.

Reads the tracked advisory (public-cves.json) and automation/modules.tsv, then
writes logs/coverage.json and the markdown summary docs/cve-coverage.md.
"""
import argparse
import glob
import json
import os
import re


def load_cves(path):
    with open(path, encoding="utf-8") as fh:
        doc = json.load(fh)
    cves = set()
    for v in doc.get("vulnerabilities") or []:
        raw = (v.get("cve") or "").strip()
        tokens = [t for t in raw.replace("，", ",").split(",") if t.strip()]
        if not tokens:
            tokens = [raw]
        for tok in tokens:
            parts = tok.replace(" / ", "/").split("/")
            for p in parts:
                p = p.strip().upper()
                if p.startswith("CVE-"):
                    cves.add(p)
    return cves


def load_modules(path):
    mods = []
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            parts = line.rstrip("\n").split("\t")
            if not parts or not parts[0]:
                continue
            mods.append({
                "id": parts[0],
                "cve": parts[1] if len(parts) > 1 else "",
                "tier": parts[2] if len(parts) > 2 else "",
                "component": parts[3] if len(parts) > 3 else "",
            })
    return mods


def expand_cve_tokens(raw, known):
    """Split a module CVE field and expand bare aliases (112614 -> CVE-2026-112614).

    Composite fields such as "CVE-2026-112633 / 112614" carry the year only on
    the first token; the bare number is resolved against the advisory.
    """
    parts = [p.strip().upper() for p in raw.replace(" / ", "/").split("/") if p.strip()]
    years = set()
    for p in parts:
        m = re.fullmatch(r"CVE-(\d{4})-\d+", p)
        if m:
            years.add(m.group(1))
    if not years:
        years = {c.split("-")[1] for c in known if c.startswith("CVE-")}
    out = []
    for p in parts:
        if p.startswith("CVE-"):
            out.append(p)
        elif p.isdigit():
            for y in years:
                cand = f"CVE-{y}-{p}"
                if cand in known:
                    out.append(cand)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cves", default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "..", "public-cves.json"))
    ap.add_argument("--modules", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "modules.tsv"))
    ap.add_argument("--out-json", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "logs", "coverage.json"))
    ap.add_argument("--out-md", default=os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "docs", "cve-coverage.md"))
    args = ap.parse_args()

    cves = load_cves(args.cves)
    mods = load_modules(args.modules)

    module_cves = {}
    for m in mods:
        module_cves[m["id"]] = expand_cve_tokens(m["cve"], cves)

    covered = sorted(set(t for toks in module_cves.values() for t in toks) & cves)

    result = {
        "advisory_cves": len(cves),
        "covered_cves": len(covered),
        "uncovered_cves": len(cves) - len(covered),
        "modules": len(mods),
        "covered_modules": [m for m in mods if any(c in cves for c in module_cves[m["id"]])],
        "uncovered_modules": [m for m in mods if not any(c in cves for c in module_cves[m["id"]])],
        "covered_cve_list": covered,
    }
    os.makedirs(os.path.dirname(args.out_json), exist_ok=True)
    with open(args.out_json, "w", encoding="utf-8") as fh:
        json.dump(result, fh, indent=2)
        fh.write("\n")

    lines = []
    lines.append("# iOS 27.2 advisory coverage (CVE-2026-112611 .. 2026-113912)")
    lines.append("")
    lines.append(f"- Advisory CVEs: {len(cves)}")
    lines.append(f"- Covered by Cinder27 modules (intersection): {len(covered)}")
    lines.append(f"- Uncovered: {len(cves) - len(covered)}")
    lines.append(f"- Modules: {len(mods)}")
    lines.append("")
    lines.append("| Module | CVE | Tier | Component | Status |")
    lines.append("| --- | --- | --- | --- | --- |")
    for m in mods:
        c = m["cve"]
        status = "covered" if any(x in cves for x in module_cves[m["id"]]) else "untested"
        lines.append(f"| `{m['id']}` | {c} | {m['tier']} | {m['component']} | {status} |")
    lines.append("")
    lines.append("Uncovered advisory CVEs not exercised by any module:")
    lines.append("")
    for c in sorted(cves - set(covered)):
        lines.append(f"- {c}")
    lines.append("")

    with open(args.out_md, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))

    print(f"wrote {args.out_md}")
    print(f"wrote {args.out_json}")


if __name__ == "__main__":
    main()
