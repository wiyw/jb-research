#!/usr/bin/env bash

set -euo pipefail
source "$(dirname "$0")/lib/common.sh"
cd "$REPO_ROOT"

fail=0
report_fail() {
  printf 'FAIL: %s\n' "$*" >&2
  fail=1
}

echo "==> shell syntax"
while IFS= read -r -d '' file; do
  case "$(sed -n '1p' "$file")" in
    *"/sh"|*" sh") sh -n "$file" || report_fail "$file" ;;
    *) bash -n "$file" || report_fail "$file" ;;
  esac
done < <(git ls-files -z -- '*.sh')

echo "==> shellcheck"
if command -v shellcheck >/dev/null 2>&1; then
  while IFS= read -r -d '' file; do
    shellcheck -e SC1091 "$file" || report_fail "shellcheck: $file"
  done < <(git ls-files -z -- 'scripts/*.sh')
else
  echo "shellcheck not installed; skipping"
fi

echo "==> Python compile"
while IFS= read -r -d '' file; do
  python3 -m py_compile "$file" || report_fail "$file"
done < <(git ls-files -z -- '*.py')

echo "==> JSON"
for file in public-cves.json research/automation/external-pocs.json; do
  if [ ! -f "$file" ]; then
    report_fail "missing $file"
    continue
  fi
  python3 -m json.tool "$file" >/dev/null || report_fail "$file"
done

echo "==> JSONL"
while IFS= read -r -d '' file; do
  if ! python3 - "$file" <<'PY'
import json
import sys

for number, line in enumerate(open(sys.argv[1], encoding="utf-8"), 1):
    line = line.strip()
    if not line:
        continue
    try:
        json.loads(line)
    except Exception as exc:
        raise SystemExit(f"{sys.argv[1]}:{number}: {exc}")
PY
  then
    report_fail "$file"
  fi
done < <(git ls-files -z -- '*.jsonl')

echo "==> relative links"
mapfile -t md_files < <(git ls-files -- 'README.md' 'docs/*.md')
python3 scripts/check-links.py "${md_files[@]}" || report_fail "relative links"

echo "==> pocs layout"
if [ -n "$(find pocs -maxdepth 1 -name 'CVE-*' -print -quit)" ]; then
  report_fail "top-level CVE entries under pocs/"
fi
tmp_grep="$(mktemp "${TMPDIR:-/tmp}/jb-check.XXXXXX")"
if git grep -n -F 'pocs/CVE-' -- '*.md' ':!analysis' >"$tmp_grep" 2>/dev/null; then
  cat "$tmp_grep" >&2
  report_fail "stale pocs/CVE- references"
fi
rm -f "$tmp_grep"

echo "==> CJK in Markdown"
if ! python3 - <<'PY'
import subprocess
import sys

files = subprocess.check_output(["git", "ls-files", "-z", "--", "*.md"]).split(b"\0")
bad = []
for raw in files:
    if not raw:
        continue
    name = raw.decode()
    text = open(name, encoding="utf-8").read()
    if any(
        "\u4e00" <= c <= "\u9fff"
        or "\u3040" <= c <= "\u30ff"
        or "\uff66" <= c <= "\uff9d"
        for c in text
    ):
        bad.append(name)
if bad:
    print("CJK found in: " + ", ".join(bad), file=sys.stderr)
    raise SystemExit(1)
PY
then
  report_fail "CJK check"
fi

if [ "$fail" -ne 0 ]; then
  exit 1
fi
echo "all checks passed"
