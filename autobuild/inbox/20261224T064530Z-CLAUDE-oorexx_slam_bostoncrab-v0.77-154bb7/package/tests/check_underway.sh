#!/bin/sh
# What is under way, and several things in one sentence (v0.77): "was baking a
# cake", clauses joined by and or while, lists with a time for each item, a
# place or time said first, "it took", percent, "more boys than girls", "a dog
# called Rex", adverbs passed over, plurals. Each case of tests/underway/cases.txt is name|cast|story;
# compared with tests/underway/expect.txt ("accept" as argument rewrites it).
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL underway: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL underway: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
keep = ('each', 'per', 'time', 'amount', 'counted', 'measure', 'for', 'by', 'compare', 'than', 'recipient', 'at', 'content')
for k, p in sorted(d['propositions'].items()):
    r = {x: p['roles'][x] for x in keep if x in p['roles']}
    r.update({x: p[x] for x in ('underwayd', 'total', 'when') if x in p})
    if r: print(k, p['event']['concept'], json.dumps(r, sort_keys=True))
for f in d['findings']: print(f.get('text'))
PY
done < tests/underway/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/underway/expect.txt
diff tests/underway/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/underway/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS underway: $n cases" || echo "FAIL underway"
exit $r
