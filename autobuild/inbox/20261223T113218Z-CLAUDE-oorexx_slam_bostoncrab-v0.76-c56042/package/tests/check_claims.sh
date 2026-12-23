#!/bin/sh
# Claims compared by structure (v0.65, claims.cls and claim_diff.rex).
# Adrian Sutherland's case: "The tests passed on macOS" then "... on macOS
# and Linux" is WIDENED, adds linux. Reads also check the v0.65 reading:
# a name typed by its first sentence, "every", "each", "all" and "everywhere" (v0.66), a list of names after a preposition,
# "pass" chosen by its subject ("the dog passed the house" stays movement), and a group as its members' kind.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.." || exit 1
d=tests/claims
rexx compile.rex . > /dev/null || { echo "FAIL claims: compile"; exit 1; }
fails=0
while IFS='|' read -r pair want; do
  [ -z "$pair" ] && continue
  got=$(rexx claim_diff.rex $d/story.txt $pair vocab=. 2>&1 | tail -1)
  if [ "$got" != "$want" ]; then
    echo "FAIL claims $pair: got \"$got\", want \"$want\""
    fails=$((fails + 1))
  fi
done < $d/expect.txt
rexx read_story.rex $d $d/out vocab=. quiet > /dev/null 2>&1
python3 - "$d/out/reading.json" <<'PY' || fails=$((fails + 1))
import json, sys
d = json.load(open(sys.argv[1]))
e, p = d['entities'], d['propositions']
bad = []
names = {k: v for k, v in e.items() if 'name' in v}
for k, v in names.items():
    if v['concept']['concept'] != 'system~04384144-n': bad.append(k + ' ' + v['name'] + ' is not a system')
groups = [v for v in e.values() if 'members' in v]
# two groups, "macOS and Linux" ("all the operating systems" is that group again; "all operating systems" is every system, v0.67) and "Linux and macOS": groups are not
# merged by members (a story's "we" depends on which group is newest);
# claims.cls compares them by members, so lines 4 and 5 are SAME
if len(groups) != 2: bad.append('%d groups, want 2' % len(groups))
for g in groups:
    if g['concept']['concept'] != 'system~04384144-n': bad.append('a group is not a group of systems')
ev = [v['event']['concept'] for v in p.values()]
if ev.count('pass~02530710-v') < 9: bad.append('passed is not passing a test: ' + ' '.join(ev))
if 'pass' not in ev: bad.append('the dog did not pass by (movement sense)')
# v0.66: "all trees" with no tree known is every tree (line 16)
# v0.67: "platform" is the computing platform when systems are in the scene
l17 = [v for v in p.values() if v.get('line') == 17]
if not l17 or 'platform~03968979-n' not in json.dumps(l17[0].get('roles', {})): bad.append('"every platform" is not the computing platform')
l16 = [v for v in p.values() if v.get('line') == 16]
if not l16 or 'every' not in json.dumps(l16[0].get('roles', {})): bad.append('"all trees" with none known is not every tree')
if [l for l in d['lines'] if 'unread' in l]: bad.append('unread lines')
for b in bad: print('FAIL claims reading:', b)
sys.exit(1 if bad else 0)
PY
rm -rf $d/out
if [ $fails -eq 0 ]; then echo "PASS claims: $(grep -c . $d/expect.txt) comparisons and the reading of tests/claims"; exit 0; fi
exit 1
