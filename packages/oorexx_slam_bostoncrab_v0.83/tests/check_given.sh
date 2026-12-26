#!/bin/sh
# Conditions and words left out (v0.78): "If X, Y" and "Y if X", may and would,
# "the rest", "18 more", "some got off", lists without commas, "did" as a verb,
# "only". Each case of tests/given/cases.txt is name|cast|story;
# compared with tests/given/expect.txt ("accept" as argument rewrites it).
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL given: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL given: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
keep = ('each', 'per', 'time', 'amount', 'counted', 'measure', 'for', 'by', 'compare', 'than', 'recipient', 'at', 'content')
for k, p in sorted(d['propositions'].items()):
    r = {x: p['roles'][x] for x in keep if x in p['roles']}
    r.update({x: p[x] for x in ('supposed', 'given', 'total', 'when') if x in p})
    if r: print(k, p['event']['concept'], json.dumps(r, sort_keys=True))
for f in d['findings']: print(f.get('text'))
PY
done < tests/given/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/given/expect.txt
diff tests/given/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/given/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS given: $n cases" || echo "FAIL given"
exit $r
