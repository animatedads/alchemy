#!/bin/sh
# Suppositions and everyday counting (v0.76): "If Mara ate two acorns.", sweet
# and salty cookies counted apart, cups of flour and of sugar, "now ... left",
# "some of", "will", wholes ("in total"), when and with whom, and small words
# that are never names. Each case of tests/suppose/cases.txt is name|cast|story;
# compared with tests/suppose/expect.txt ("accept" as argument rewrites it).
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL suppose: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL suppose: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
keep = ('each', 'per', 'time', 'amount', 'counted', 'measure', 'for', 'by', 'compare', 'than', 'recipient')
for k, p in sorted(d['propositions'].items()):
    r = {x: p['roles'][x] for x in keep if x in p['roles']}
    r.update({x: p[x] for x in ('supposed', 'total', 'when') if x in p})
    if r: print(k, p['event']['concept'], json.dumps(r, sort_keys=True))
for f in d['findings']: print(f.get('text'))
PY
done < tests/suppose/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/suppose/expect.txt
diff tests/suppose/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/suppose/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS suppose: $n cases" || echo "FAIL suppose"
exit $r
