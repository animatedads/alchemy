#!/bin/sh
# Names with states (v0.72). Tom Dyer's rule, 22 December 2026: "Old Sal" is
# Sal who has the state old; Circular Quay is a quay with the state circular;
# black Jackson and white Jackson are two Jacksons, and a bare "Jackson" is
# then ambiguous. Each case of tests/names/cases.txt is name|cast|story;
# compared with tests/names/expect.txt ("accept" as argument rewrites it).
# Architecture and rule: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL names: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL names: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
for k, e in sorted(d['entities'].items()):
    if 'name' in e: print(k, e['name'], e['concept']['concept'], ' '.join(a['concept'] for a in e.get('attrs', [])))
for f in d['findings']: print(f.get('text'))
PY
done < tests/names/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/names/expect.txt
diff tests/names/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/names/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS names: $n cases" || echo "FAIL names"
exit $r
