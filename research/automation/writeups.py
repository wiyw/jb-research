#!/usr/bin/env python3
"""Generate per-PoC writeups from the module list, advisory and latest sweep.

- research/cves/CVE-<id>.md for every CVE that has a module
- research/<module>.md for modules with no CVE
- research/INDEX.md

Upstream Cinder27 sources are fetched under pocs/external/cinder27; logs live
under research/logs.
"""
import glob
import json
import os
import re
import textwrap

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
REPO = os.path.dirname(ROOT)
POCS = os.path.join(REPO, "pocs")
UPSTREAM = os.path.join(POCS, "external", "cinder27")
LOGS = os.path.join(ROOT, "logs")
OUT = ROOT
CVES_DIR = UPSTREAM
WRITEOUT_DIR = os.path.join(OUT, "cves")

with open(os.path.join(REPO, "public-cves.json"), encoding="utf-8") as fh:
    doc = json.load(fh)
advisory = {}
for v in doc.get("vulnerabilities") or []:
    notes = {n.get("title"): n.get("text", "") for n in (v.get("notes") or [])}
    advisory[v.get("cve")] = {
        "title": v.get("title", ""),
        "impact": notes.get("Impact", ""),
        "description": notes.get("Description", ""),
    }

external = {}
try:
    with open(os.path.join(HERE, "external-pocs.json"), encoding="utf-8") as fh:
        external = json.load(fh)
except FileNotFoundError:
    pass
for cve, info in external.items():
    entry = advisory.setdefault(cve, {"title": "", "impact": "", "description": ""})
    for key in ("title", "impact", "description"):
        if info.get(key):
            entry[key] = info[key]
    entry["pocs"] = info.get("pocs") or []

modules = []
with open(os.path.join(HERE, "modules.tsv"), encoding="utf-8") as fh:
    for line in fh:
        parts = line.rstrip("\n").split("\t")
        if not parts or not parts[0]:
            continue
        modules.append({
            "id": parts[0],
            "cve": parts[1] if len(parts) > 1 else "",
            "tier": parts[2] if len(parts) > 2 else "",
            "component": parts[3] if len(parts) > 3 else "",
        })

rows = {}
try:
    with open(os.path.join(LOGS, "validation-latest.json"), encoding="utf-8") as fh:
        rows = {r["module"]: r for r in json.load(fh)}
except FileNotFoundError:
    pass
annotations = {}
try:
    with open(os.path.join(LOGS, "annotations.json"), encoding="utf-8") as fh:
        annotations = json.load(fh)
except FileNotFoundError:
    pass

swift = ""
for path in glob.glob(os.path.join(UPSTREAM, "Sources", "Catalog*.swift")):
    with open(path, encoding="utf-8") as fh:
        swift += fh.read() + "\n"


def load_english():
    """Read the English rows from ModuleText.swift (the app's own en table)."""
    path = os.path.join(UPSTREAM, "Sources", "ModuleText.swift")
    try:
        with open(path, encoding="utf-8") as fh:
            src = fh.read()
    except FileNotFoundError:
        return {}
    rows = {}
    starts = list(re.finditer(r'"([^"]+)":\s*Row\(', src))
    for i, match in enumerate(starts):
        mid = match.group(1)
        end = starts[i + 1].start() if i + 1 < len(starts) else len(src)
        chunk = src[match.end():end]
        title = re.search(r'title:\s*"((?:[^"\\]|\\.)*)"', chunk)
        blocks = re.findall(r'"""(.*?)"""', chunk, re.S)
        if len(blocks) < 2:
            continue
        rows[mid] = {
            "title": title.group(1) if title else "",
            "summary": textwrap.dedent(blocks[0]).strip(),
            "notes": textwrap.dedent(blocks[1]).strip(),
        }
    return rows


ENGLISH = load_english()


def meta(mid):
    idx = swift.find('id: "%s"' % mid)
    out = {"primitive": "", "reach": "", "summary": "", "notes": "", "title": ""}
    if idx >= 0:
        window = swift[max(0, idx - 200): idx + 4000]
        m = re.search(r"primitive:\s*\.(\w+)", window)
        if m:
            out["primitive"] = m.group(1)
        m = re.search(r"reach:\s*\.(\w+)", window)
        if m:
            out["reach"] = m.group(1)
    out.update(ENGLISH.get(mid) or {})
    return out


def cve_tokens(cve):
    parts = [tok.strip().upper() for tok in cve.replace(" / ", "/").split("/") if tok.strip()]
    years = set()
    for tok in parts:
        m = re.fullmatch(r"CVE-(\d{4})-\d+", tok)
        if m:
            years.add(m.group(1))
    if not years:
        years = {c.split("-")[1] for c in advisory if c.startswith("CVE-")}
    tokens = []
    for tok in parts:
        if tok.startswith("CVE-"):
            tokens.append(tok)
        elif tok.isdigit():
            for year in years:
                cand = "CVE-%s-%s" % (year, tok)
                if cand in advisory:
                    tokens.append(cand)
    return tokens


PRIMITIVE = {
    "oobWrite": "OOB write", "oobRead": "OOB read", "uaf": "UAF",
    "infoLeak": "info leak", "typeConfusion": "type confusion",
    "intOverflow": "integer overflow", "probe": "probe",
}
REACH = {
    "inProcess": "in-process", "systemProcess": "system process",
    "kernel": "kernel", "entitlementGated": "entitlement-gated",
    "radio": "radio", "peripheral": "peripheral",
}


def result_block(mid, cve="", heading=True):
    r = rows.get(mid) or {}
    m = meta(mid)
    lines = []
    if heading:
        lines.append("### `%s` — %s" % (mid, modules_by_id[mid]["component"] or "—"))
        lines.append("")
    bits = []
    if modules_by_id[mid]["tier"]:
        bits.append("tier %s" % modules_by_id[mid]["tier"])
    if m["primitive"]:
        bits.append(PRIMITIVE.get(m["primitive"], m["primitive"]))
    if m["reach"]:
        bits.append(REACH.get(m["reach"], m["reach"]))
    if bits:
        lines.append("- " + ", ".join(bits))
    if m["summary"]:
        lines.append("- Summary: " + m["summary"].replace("\n", " "))
    if r and r.get("verdict") not in (None, "", "not-run"):
        verdict = r.get("verdict", "?")
        when = r.get("at", "")
        ms = r.get("elapsed_ms", 0) or 0
        if verdict == "died":
            sig = " ".join(x for x in [r.get("exception", ""), r.get("codes", ""),
                                       r.get("frame0", ""), r.get("frame1", "")] if x)
            lines.append("- Latest result: **died** after %s ms (%s)" % (ms, when))
            lines.append("- Crash: `%s`" % sig)
            crash = r.get("crash_file") or ""
            if crash:
                lines.append("- Report: [%s](logs/crashes/%s)" % (os.path.basename(crash), os.path.basename(crash)))
        else:
            head = r.get("headline") or "(no headline)"
            lines.append("- Latest result: **%s** after %s ms (%s) — %s" % (verdict, ms, when, head))
    else:
        lines.append("- Latest result: not run in the tracked sweep")
    ann = annotations.get(mid) or {}
    if ann.get("note"):
        lines.append("- Note: " + ann["note"])
    if m["notes"]:
        lines.append("- Source notes: " + m["notes"].replace("\n", " "))
    if mid == "cs.icc":
        local = os.path.join(UPSTREAM, "Sources", "CatalogExtra.swift")
        if os.path.exists(local):
            rel = os.path.relpath(local, WRITEOUT_DIR).replace(os.sep, "/")
            lines.append("- Source: [Sources/CatalogExtra.swift](%s)" % rel)
    elif cve:
        local = os.path.join(CVES_DIR, cve, cve + ".swift")
        if os.path.exists(local):
            rel = os.path.relpath(local, WRITEOUT_DIR).replace(os.sep, "/")
            lines.append("- Source: [%s.swift](%s)" % (cve, rel))
    return "\n".join(lines)


modules_by_id = {m["id"]: m for m in modules}
cve_to_modules = {}
for m in modules:
    for tok in cve_tokens(m["cve"]):
        cve_to_modules.setdefault(tok, []).append(m["id"])

os.makedirs(OUT, exist_ok=True)

cve_dirs = sorted(d for d in os.listdir(CVES_DIR) if re.fullmatch(r"CVE-\d{4}-\d+", d))
for cve in sorted(set(cve_dirs) | set(cve_to_modules)):
    info = advisory.get(cve, {})
    lines = ["# %s — %s" % (cve, info.get("title", "untitled")), ""]
    if info.get("impact"):
        lines.append("- **Impact:** " + info["impact"])
    if info.get("description"):
        lines.append("- **Description:** " + info["description"])
    lines.append("")
    lines.append("## Modules")
    lines.append("")
    for mid in cve_to_modules.get(cve, []):
        lines.append(result_block(mid, cve))
        lines.append("")
    pocs = info.get("pocs") or []
    if pocs:
        lines.append("## Public PoCs")
        lines.append("")
        for p in pocs:
            line = "- [%s](%s) — %s" % (p["repo"], p["url"], p.get("license", "unknown"))
            if p.get("note"):
                line += ". " + p["note"]
            lines.append(line)
        lines.append("")
    lines.append("## Reproduce")
    lines.append("")
    lines.append("```sh")
    lines.append("cd pocs/external/cinder27")
    lines.append("LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh")
    lines.append("python3 ../../../research/automation/summarize.py ../../../research/logs")
    lines.append("```")
    lines.append("")
    lines.append("Full device output: [`logs/VALIDATION.md`](../logs/VALIDATION.md). "
                 "Source and provenance: [`pocs/external/PROVENANCE.md`](../../pocs/external/PROVENANCE.md).")
    lines.append("")
    with open(os.path.join(OUT, "cves", cve + ".md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))

for m in modules:
    if cve_to_modules and any(m["id"] in v for v in cve_to_modules.values()):
        continue
    title = (ENGLISH.get(m["id"]) or {}).get("title") or m["component"] or "harness"
    lines = ["# `%s` — %s" % (m["id"], title), ""]
    lines.append(result_block(m["id"], heading=False))
    lines.append("")
    pocs = info.get("pocs") or []
    if pocs:
        lines.append("## Public PoCs")
        lines.append("")
        for p in pocs:
            line = "- [%s](%s) — %s" % (p["repo"], p["url"], p.get("license", "unknown"))
            if p.get("note"):
                line += ". " + p["note"]
            lines.append(line)
        lines.append("")
    lines.append("## Reproduce")
    lines.append("")
    lines.append("```sh")
    lines.append("cd pocs/external/cinder27")
    lines.append("LOGDIR=../../../research/logs MACHINE=${MACHINE:-test} bash scripts/sweep-device.sh")
    lines.append("```")
    lines.append("")
    with open(os.path.join(OUT, m["id"] + ".md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines))

index = ["# Cinder27 PoC writeups", "",
         "Generated by `automation/writeups.py` from `automation/modules.tsv`, "
         "`logs/validation-latest.json` and the iOS 27.2 advisory.", "",
         "| Module | CVE | Tier | Verdict | Writeup |",
         "| --- | --- | --- | --- | --- |"]
for m in modules:
    mid = m["id"]
    r = rows.get(mid) or {}
    toks = cve_tokens(m["cve"])
    link = ("cves/%s.md" % toks[0]) if toks else ("%s.md" % mid)
    index.append("| `%s` | %s | %s | %s | [open](%s) |" % (
        mid, m["cve"], m["tier"], r.get("verdict", "not-run"), link))
index.append("")
with open(os.path.join(OUT, "INDEX.md"), "w", encoding="utf-8") as fh:
    fh.write("\n".join(index))

print("wrote CVE writeups:", len(set(cve_dirs) | set(cve_to_modules)))
print("wrote module writeups:", len([m for m in modules if not any(m["id"] in v for v in cve_to_modules.values())]))
print("wrote", os.path.join(OUT, "INDEX.md"))
