#!/usr/bin/env python3
"""Translate Chinese runtime strings and log headlines to English.

Uses the `deep-translator` package when available: Google first, then MyMemory
(target `en-US`) as the fallback. Google's gtx endpoint is rate-limited to HTTP
429 from this host and no Cloud Translation key is configured. Run it with
`uv run --with deep-translator python automation/translate.py` so the package
does not need to be installed into the system Python.

Modes:
  (default)  fill missing `tl("...")` entries in Sources/RuntimeText.swift
  --logs     translate CJK `headline` fields in logs/run-*.jsonl
"""
import argparse
import glob
import html
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
UPSTREAM = os.path.join(os.path.dirname(ROOT), "pocs", "external", "cinder27")
CACHE = os.path.expanduser("~/.cache/jb-research/translate.json")
CJK = re.compile(r"[\u4e00-\u9fff]")


def load_cache():
    try:
        with open(CACHE, encoding="utf-8") as fh:
            return json.load(fh)
    except Exception:
        return {}


def save_cache(cache):
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    with open(CACHE, "w", encoding="utf-8") as fh:
        json.dump(cache, fh, ensure_ascii=False, indent=2, sort_keys=True)


def _deep_translate(text):
    try:
        from deep_translator import GoogleTranslator, MyMemoryTranslator
    except Exception:
        return None
    try:
        return GoogleTranslator(source="zh-CN", target="en").translate(text)
    except Exception:
        pass
    try:
        return MyMemoryTranslator(source="zh-CN", target="en-US").translate(text)
    except Exception:
        return None


def translate(text, cache):
    if text in cache:
        return cache[text]
    out = _deep_translate(text)
    if out:
        out = html.unescape(out).strip()
        if out and out.lower() != text.lower():
            cache[text] = out
            save_cache(cache)
            return out
    q = urllib.parse.quote(text)
    url = ("https://api.mymemory.translated.net/get?q=%s&langpair=zh-CN|en" % q)
    req = urllib.request.Request(url, headers={"User-Agent": "jb-research/1.0"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=30) as fh:
                data = json.load(fh)
            out = (data.get("responseData") or {}).get("translatedText") or ""
            out = html.unescape(out).strip()
            if out and out.lower() != text.lower():
                cache[text] = out
                save_cache(cache)
                time.sleep(0.4)
                return out
        except Exception as exc:
            if attempt == 3:
                print("translate failed: %s (%s)" % (text, exc), file=sys.stderr)
                return None
            time.sleep(1.5 * (attempt + 1))
    return None


def fill_runtime(cache):
    path = os.path.join(UPSTREAM, "Sources", "RuntimeText.swift")
    src = open(path, encoding="utf-8").read()
    keys = set(re.findall(r'^\s*"((?:[^"\\]|\\.)*)":\s*"', src, re.M))
    missing = {}
    for f in glob.glob(os.path.join(UPSTREAM, "Sources", "*.swift")):
        body = open(f, encoding="utf-8").read()
        for m in re.finditer(r'tl\("((?:[^"\\]|\\.)*)"\)', body):
            val = m.group(1)
            if CJK.search(val) and val not in keys:
                missing.setdefault(val, f)
    if not missing:
        print("no missing tl() keys")
        return
    added = 0
    for key, _ in missing.items():
        en = translate(key, cache)
        if not en:
            continue
        # `key` is the raw Swift literal body (it may contain \n escapes), so
        # quote it verbatim; JSON-encoding it would double the backslash.
        src = src.replace("\n    ]\n}", '\n        "%s": %s,\n    ]\n}' % (
            key, json.dumps(en, ensure_ascii=False)), 1)
        added += 1
    open(path, "w", encoding="utf-8").write(src)
    print("added %d runtime translations" % added)


def translate_logs(cache):
    changed = 0
    for path in sorted(glob.glob(os.path.join(ROOT, "logs", "run-*.jsonl"))):
        lines = open(path, encoding="utf-8").read().splitlines()
        out = []
        dirty = False
        for line in lines:
            if not line.strip():
                out.append(line)
                continue
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                out.append(line)
                continue
            head = row.get("headline") or ""
            if CJK.search(head):
                en = translate(head, cache)
                if en:
                    row["headline"] = en
                    dirty = True
                    changed += 1
            out.append(json.dumps(row, ensure_ascii=False))
        if dirty:
            open(path, "w", encoding="utf-8").write("\n".join(out) + "\n")
    print("translated %d log headlines" % changed)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--logs", action="store_true")
    args = ap.parse_args()
    cache = load_cache()
    fill_runtime(cache)
    if args.logs:
        translate_logs(cache)


if __name__ == "__main__":
    main()
