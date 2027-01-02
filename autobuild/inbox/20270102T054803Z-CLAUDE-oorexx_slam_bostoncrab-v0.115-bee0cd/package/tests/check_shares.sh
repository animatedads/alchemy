#!/bin/sh
# What is left, shares and counts (v0.73): "the remaining acorns", "half of the
# acorns", "two of the acorns", "her five acorns", and the count of what someone
# has after eating and giving. Each case of tests/shares/cases.txt is
# name|cast|story; compared with tests/shares/expect.txt ("accept" as argument
# rewrites it). Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL shares: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL shares: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])))
for k, e in sorted(d['entities'].items()):
    print(k, e.get('name', e['concept']['concept']), json.dumps({x: e[x] for x in ('amount', 'plural', 'remaining', 'share', 'of', 'owner') if x in e}))
for f in d['findings']: print(f.get('text'))
PY
done < tests/shares/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/shares/expect.txt
diff tests/shares/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/shares/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS shares: $n cases" || echo "FAIL shares"
exit $r
