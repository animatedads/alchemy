#!/bin/sh
# Each, every, per and prices (v0.75): "four acorns each", "each of the jars",
# "$12 an hour", "every day", "three pizzas for $2 each", and what they do to
# the counts. Each case of tests/each/cases.txt is name|cast|story; compared
# with tests/each/expect.txt ("accept" as argument rewrites it).
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL each: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL each: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
keep = ('each', 'per', 'time', 'amount', 'counted', 'measure', 'for', 'by', 'compare', 'than', 'recipient')
for k, p in sorted(d['propositions'].items()):
    r = {x: p['roles'][x] for x in keep if x in p['roles']}
    if r: print(k, p['event']['concept'], json.dumps(r, sort_keys=True))
for f in d['findings']: print(f.get('text'))
PY
done < tests/each/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/each/expect.txt
diff tests/each/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/each/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS each: $n cases" || echo "FAIL each"
exit $r
