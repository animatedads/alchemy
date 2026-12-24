#!/bin/sh
# Money, ages and comparisons said in short (v0.74): "$30", "paid $5 for the
# pizza", "12 years old", "than Tim does"; counts that follow buying, selling,
# paying, spending and earning; and a noun that is the verb of its clause
# ("the pizza costs"). Each case of tests/money/cases.txt is name|cast|story;
# compared with tests/money/expect.txt ("accept" as argument rewrites it).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL money: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL money: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
keep = ('amount', 'counted', 'measure', 'for', 'by', 'compare', 'than', 'recipient')
for k, p in sorted(d['propositions'].items()):
    r = {x: p['roles'][x] for x in keep if x in p['roles']}
    if r: print(k, p['event']['concept'], json.dumps(r, sort_keys=True))
for f in d['findings']: print(f.get('text'))
PY
done < tests/money/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/money/expect.txt
diff tests/money/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/money/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS money: $n cases" || echo "FAIL money"
exit $r
