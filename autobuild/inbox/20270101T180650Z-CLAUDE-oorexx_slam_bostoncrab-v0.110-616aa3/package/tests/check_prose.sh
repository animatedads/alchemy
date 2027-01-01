#!/bin/sh
# Ordinary written English (v0.79): the writer (I), the reader (you) and we;
# contractions; the present tense kept; the text's own words said back; whole
# names; words the reading lost, listed; "After X, Y", when, while, because,
# before; "I think S"; "a member of our family", "my best friend"; sentences
# only half read, refused. v0.80: who, that, which, or none of them ("the book
# Tom read"); this and that; words of degree; openers; nothing; able to; one
# subject for two verbs with will or but; "after he ate". v0.81: pronouns
# whose person is not named; asked and left open; requests; more and less;
# perhaps; nobody said to have done it. Each case of tests/prose/cases.txt is
# name|cast|story; compared with tests/prose/expect.txt ("accept" rewrites it).
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
o=$(mktemp -d)
rexx compile.rex . > /dev/null || { echo "FAIL prose: compile"; exit 1; }
while IFS='|' read -r n cast story; do
  mkdir -p "$o/$n"
  printf '%s\n' $cast > "$o/$n/cast.words"
  printf '%s\n' "$story" | sed 's/\. /.\n/g' > "$o/$n/story.txt"
  rexx read_story.rex "$o/$n" "$o/$n/out" vocab=. quiet > /dev/null 2>&1
  [ -f "$o/$n/out/reading.json" ] || { echo "FAIL prose: case $n gave no reading" >&2; rm -rf "$o"; exit 1; }
  echo "== $n"
  python3 - "$o/$n/out/reading.json" "$n" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
for l in d['lines']: print(l['line'], ' '.join(r['said'] for r in l.get('read', [])), ' '.join('UNREAD ' + u for u in l.get('unread', [])), 'LOST ' + ' '.join(map(str, l['lost'])) if l.get('lost') else '')
keep = ('each', 'per', 'time', 'amount', 'counted', 'measure', 'for', 'by', 'compare', 'than', 'recipient', 'content', 'ident', 'kind', 'place', 'until', 'without', 'about', 'worth', 'like', 'because', 'instead')
for k, p in sorted(d['propositions'].items()):
    roles = p.get('roles', {})
    r = {x: roles[x] for x in keep if x in roles}
    r.update({x: p[x] for x in ('supposed', 'tense', 'link', 'linked', 'passedOver', 'describes', 'open', 'more', 'asked', 'hedge', 'notQuite', 'only', 'another', 'scale', 'asBefore', 'alsoFits') if x in p})
    if sys.argv[2].startswith('said-of'): r.update({x: roles[x] for x in ('attr', 'measure') if x in roles})      # v0.92: the sense chosen
    if sys.argv[2].startswith('done-to'): r['event'] = p['event']      # v0.93: the sense chosen, with its id
    if sys.argv[2].startswith('done-to-noun') and isinstance(roles.get('patient'), dict) and 'entity' in roles['patient']: r['thing'] = d['entities'][roles['patient']['entity']].get('concept')      # v0.95: the noun's sense
    if sys.argv[2].startswith('two-objects'): r.update({x: roles[x] for x in ('agent', 'patient', 'recipient') if x in roles})      # v0.97: who was given what
    if sys.argv[2].startswith('who-'): r.update({x: roles[x] for x in ('agent', 'holder', 'patient') if x in roles})      # v0.94: who the pronoun is
    if r: print(k, p['event']['concept'], json.dumps(r, sort_keys=True))
for k, e in sorted(d['entities'].items()):
    r = {x: e[x] for x in ('person', 'fullName', 'demo') if x in e}
    if sys.argv[2].startswith('said-of') and e.get('attrs'): r['attrs'] = e['attrs']
    if r: print(k, json.dumps(r, sort_keys=True))
for f in d['findings']: print(f.get('text'))
PY
done < tests/prose/cases.txt > "$o/all.txt"
[ "$1" = accept ] && cp "$o/all.txt" tests/prose/expect.txt
diff tests/prose/expect.txt "$o/all.txt"; r=$?
n=$(grep -c . tests/prose/cases.txt); rm -rf "$o"
[ $r -eq 0 ] && echo "PASS prose: $n cases" || echo "FAIL prose"
exit $r
