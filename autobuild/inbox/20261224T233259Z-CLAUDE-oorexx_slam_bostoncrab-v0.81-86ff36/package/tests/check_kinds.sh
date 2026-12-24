#!/bin/sh
# Labelled things, numbered things and the unknownKinds switch (v0.71).
# Reads tests/kinds twice, switch off and on, against expect.off and
# expect.on: one line per story line, its sentence said back or UNREAD,
# then the entities that carry a name or an ordinal, then kindsTaken.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
d=tests/kinds
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL kinds: compile"; exit 1; }
fails=0
for s in off on; do
  opt=; [ $s = on ] && opt=unknownKinds
  rexx read_story.rex $d "$o/$s" vocab=. quiet $opt > /dev/null 2>&1
  python3 - "$o/$s/reading.json" > "$o/$s.txt" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']:
    print(l['line'], 'UNREAD' if 'unread' in l else ' '.join(r['said'] for r in l['read']))
for k, e in sorted(d['entities'].items()):
    if 'name' in e or 'ordinal' in e: print(k, e['concept']['concept'], e.get('name', e.get('ordinal')))
print('kindsTaken', ' '.join('%s/%s/%d' % (x['word'], 'new' if x.get('unknown') else 'known', x['line']) for x in d['kindsTaken']) if 'kindsTaken' in d else 'absent')
PY
  if [ "$1" = accept ]; then cp "$o/$s.txt" $d/expect.$s; fi
  if ! diff $d/expect.$s "$o/$s.txt"; then echo "FAIL kinds: switch $s"; fails=1; fi
done
rm -rf "$o"
[ $fails -eq 0 ] && echo "PASS kinds: tests/kinds with the switch off and on"
exit $fails
