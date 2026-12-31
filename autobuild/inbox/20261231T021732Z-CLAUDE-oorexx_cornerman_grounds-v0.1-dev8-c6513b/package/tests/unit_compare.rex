/* unit_compare.rex -- GP01 to GP12 of tests/expected.txt, without the core. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
fails = 0
BASE = '"claims":[{"id":"X","settleAt":"DOCUMENTARY"},{"id":"Y"}],"decisions":[{"id":"D","restsOn":["X"],"needsSettled":["X"]},{"id":"DY","restsOn":["Y"]}]'
e1 = ev('E1', 'X', 'SUPPORT', 'DOCUMENTARY'); e1t = ev('E1', 'X', 'SUPPORT', 'TESTIMONY'); e2 = ev('E2', 'Y', 'SUPPORT', 'TESTIMONY'); e3 = ev('E3', 'Y', 'SUPPORT', 'STYLOMETRIC')
/* GP01 */
z = cmp(BASE, e1','e2, e2','e1)
call report 'GP01', z['differsIn'] == 'AGREE' & z['sameOutcome'] == 1 & n(z, 'classedDifferently wiredDifferently sourcedDifferently onlyA onlyB claims decisions') = 0, z['raw']
/* GP02 */
z = cmp(BASE, e1','e2, e1t','e2); x = z['classedDifferently'][1]; c = z['claims'][1]
call report 'GP02', z['differsIn'] == 'CATEGORISATION' & z['classedDifferently']~items = 1 & x['id'] == 'E1' & x['a']['class'] == 'DOCUMENTARY' & x['b']['class'] == 'TESTIMONY' & z['claims']~items = 1 & c['id'] == 'X' & c['a'] == 'SETTLED' & c['b'] == 'SUPPORTED' & z['sameOutcome'] == 0, z['raw']
/* GP03 */
z = cmp(BASE, e2','ev('E4', 'Y', 'SUPPORT', 'TESTIMONY'), e2','ev('E4', 'Y', 'UNDERCUT', 'TESTIMONY', ',"undercuts":"E2"')); x = z['wiredDifferently'][1]
call report 'GP03', z['differsIn'] == 'STRUCTURE' & z['wiredDifferently']~items = 1 & x['id'] == 'E4' & x['a']['kind'] == 'SUPPORT' & x['b']['kind'] == 'UNDERCUT' & x['b']['undercuts'] == 'E2' & z['claims'][1]['b'] == 'DISPUTED', z['raw']
/* GP04 */
z = cmp(BASE, e1','e2, e1); y = cmp(BASE, e1, e1','e2)
call report 'GP04', z['differsIn'] == 'STRUCTURE' & z['onlyA'][1] == 'E2' & z['onlyB']~items = 0 & y['onlyB'][1] == 'E2' & y['onlyA']~items = 0 & z['claims'][1]['id'] == 'Y' & z['claims'][1]['turnsOn'][1] == 'E2', z['raw']
/* GP05 */
z = cmp(BASE, ev('E2', 'Y', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"')','ev('E5', 'Y', 'SUPPORT', 'TESTIMONY', ',"source":"Bob"'), ev('E2', 'Y', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"')','ev('E5', 'Y', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"'))
call report 'GP05', z['differsIn'] == 'STRUCTURE' & z['sourcedDifferently']~items = 1 & z['sourcedDifferently'][1] == 'E5' & z['sameOutcome'] == 1, z['raw']
/* GP06 */
z = cmp(BASE, e1','e2','e3, e1','e2','ev('E3', 'Y', 'SUPPORT', 'TESTIMONY', ',"binds":"GENERAL"'))
call report 'GP06', z['differsIn'] == 'CATEGORISATION' & z['classedDifferently'][1]['id'] == 'E3' & z['claims']~items = 0 & z['decisions']~items = 0 & z['sameOutcome'] == 1, z['raw']
/* GP07: turnsOn is true when it is tried; and two pieces that only together turn the claim */
l = ''; tried = 0
do pair over .array~of(e1','e2 '|' e1t','e2, e1','e2 '|' e1, e2','ev('E4', 'Y', 'SUPPORT', 'TESTIMONY') '|' e2','ev('E4', 'Y', 'UNDERCUT', 'DOCUMENTARY', ',"undercuts":"E2"'), e2 '|' e2','ev('R', 'Y', 'REBUT', 'DOCUMENTARY')','e3)
  parse var pair a '|' b; z = cmp(BASE, a~strip, b~strip)
  do c over z['claims']; do id over c['turnsOn']
    tried = tried + 1; new = ''
    do p over a~strip~makeArray('0A'x); p = p~strip('L', ','); if p~pos('"id":"'id'"') = 0 then new = new || p || '0A'x; end
    do p over b~strip~makeArray('0A'x); p = p~strip('L', ','); if p~pos('"id":"'id'"') > 0 & p~pos('"claim":"'c['id']'"') > 0 then new = new || p || '0A'x; end
    y = ask('weigh', '{' || BASE || ',"evidence":[' || new~strip('T', '0A'x)~changeStr('0A'x, ',') || ']}'); got = '-'; do q over y['claims']; if q['id'] == c['id'] then got = q['status']; end
    if got \== c['b'] then l = l id got c['b']
  end; end
end
z = cmp(BASE, ev('S1', 'Y', 'SUPPORT', 'TESTIMONY')','ev('S2', 'Y', 'SUPPORT', 'TESTIMONY'), ev('S1', 'Y', 'SUPPORT', 'STYLOMETRIC')','ev('S2', 'Y', 'SUPPORT', 'STYLOMETRIC')); c = z['claims'][1]
call report 'GP07', l == '' & tried >= 4 & c['a'] == 'SUPPORTED' & c['b'] == 'HINT' & c['turnsOn']~items = 0 & c['together'] == 1, tried l z['raw']
/* GP08 */
z = cmp(BASE, e1','e2, e1','e2, '{"on":"E1","reason":"the note was written a week later"}'); y = cmp(BASE, e1','e2, e1','e2, '{"on":"E1","accepted":true}'); x = cmp(BASE, e1, e1, '{"on":"E9"}'); v = cmp(BASE, e1, e1, '{"on":"E1","accepted":"yes"}')
call report 'GP08', z['differsIn'] == 'AGREE' & z['objections']['pending'][1] == 'E1' & z['objections']['accepted']~items = 0 & y['differsIn'] == 'WARRANT' & y['objections']['accepted'][1] == 'E1' & x['status'] == 'INVALID' & v['status'] == 'INVALID' & z['raw']~pos('week later') = 0, z['raw'] y['raw'] x['raw'] v['raw']
/* GP09 */
z = cmp(BASE, e1','e2, e1t','e2); d = z['decisions']
call report 'GP09', d~items = 1 & d[1]['id'] == 'D' & d[1]['a'] == 'STANDS' & d[1]['b'] == 'FALLS', z['raw']
/* GP10 */
z = ask('compare', '{' || BASE || ',"a":{"evidence":[{"id":"E1","claim":"X","kind":"SUPPORT","class":"SURE"}]},"b":{"evidence":[{"id":"E1","claim":"NONE","kind":"SUPPORT","class":"TESTIMONY"},{"id":"7","claim":"X","kind":"SUPPORT","class":"TESTIMONY","binds":"12"}],"mood":1}}'); f = ''; do x over z['invalid']; f = f x['field']; end
y = ask('compare', '{' || BASE || ',"a":{"evidence":[]}}'); x = ask('compare', '{"claims":[{"id":"1"}],"a":{},"b":{}}'); v = ask('compare', '{' || BASE || ',"evidence":[],"a":{},"b":{}}')
u = ask('compare', '{"claims":[{"id":"X"}],"a":{"evidence":[{"id":"E1","claim":"X","kind":"SUPPORT","class":"TESTIMONY"},{"id":"U1","claim":"X","kind":"UNDERCUT","class":"TESTIMONY","undercuts":"U2"},{"id":"U2","claim":"X","kind":"UNDERCUT","class":"TESTIMONY","undercuts":"U1"}]},"b":{}}')
call report 'GP10', z['status'] == 'INVALID' & strip(f) == 'a.evidence[1].class b.mood b.evidence[1].claim b.evidence[2].id b.evidence[2].binds' & z['http'] = 422 & y['invalid'][1]['field'] == 'b' & x['invalid'][1]['why']~pos('plain number') > 0 & v['invalid'][1]['field'] == 'request.evidence' & u['invalid'][1]['field'] == 'a.claims[1]', f '/' y['raw'] x['raw'] v['raw'] u['raw']
/* GP11 */
a = e1','e2','ev('E4', 'Y', 'REBUT', 'TESTIMONY')','ev('ONLYA', 'X', 'SUPPORT', 'TESTIMONY'); b = e1t','e2','ev('E4', 'Y', 'UNDERCUT', 'TESTIMONY', ',"undercuts":"E2"')','ev('ONLYB', 'Y', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"')
z = cmp(BASE, a, b); y = cmp(BASE, b, a); l = ''
if z['differsIn'] \== y['differsIn'] | z['onlyA'][1] \== y['onlyB'][1] | z['onlyB'][1] \== y['onlyA'][1] | z['claims']~items \= y['claims']~items | z['decisions']~items \= y['decisions']~items then l = l 'lists'
do i = 1 to z['claims']~items; if z['claims'][i]['a'] \== y['claims'][i]['b'] | z['claims'][i]['b'] \== y['claims'][i]['a'] | z['claims'][i]['id'] \== y['claims'][i]['id'] then l = l 'claim' i; end
do i = 1 to z['classedDifferently']~items; if z['classedDifferently'][i]['a']['class'] \== y['classedDifferently'][i]['b']['class'] then l = l 'class' i; end
do i = 1 to z['wiredDifferently']~items; if z['wiredDifferently'][i]['a']['kind'] \== y['wiredDifferently'][i]['b']['kind'] then l = l 'wire' i; end
call report 'GP11', l == '' & z['claims']~items = 1 & z['wiredDifferently']~items = 1 & z['classedDifferently']~items = 1, l z['raw'] y['raw']
/* GP12 */
o = .GroundsDoor~ask('', 'compare', .GroundsWords~examples['compare']); o2 = .GroundsDoor~ask('', 'compare', '{}'); w = .json~new~fromJson(.GroundsDoor~words['body']); nm = ''; do f over w['fields']['compare']; nm = nm f['name']~word(1); end
z = .json~new~fromJson(o['body']); p = .GroundsDoor~door('', 'POST', '/api/grounds/compare', '', .GroundsWords~examples['compare'])
call report 'GP12', .GroundsDoor~decided(o) = 1 & .GroundsDoor~decided(o2) = 0 & o['status'] = 200 & z['differsIn'] == 'CATEGORISATION' & z['claims'][1]['turnsOn'][1] == 'NOTE' & z['decisions'][1]['id'] == 'REFUSE' & nm~pos('a,') > 0 & w['words']~hasIndex('WARRANT') & p['body'] == o['body'], o['body']~left(300) nm
if fails = 0 then say 'unit_compare: 12 PASS, 0 FAIL'
exit fails > 0

report: procedure expose fails
  use arg id, ok, detail
  if ok == 1 then say id 'PASS'; else do; fails = fails + 1; say id 'FAIL' detail~string~left(1700); end
  return
ev: procedure
  use arg id, claim, kind, class, more = ''; return '{"id":"'id'","claim":"'claim'","kind":"'kind'","class":"'class'"'more'}' || '0A'x
cmp: procedure
  use arg C, a, b, obj = ''
  t = '{' || C || ',"a":{"by":"one","evidence":[' || a~changeStr('0A'x, '') || ']},"b":{"evidence":[' || b~changeStr('0A'x, '') || ']}'; if obj \== '' then t = t || ',"objections":[' || obj || ']'
  return ask('compare', t || '}')
ask: procedure
  use arg what, text
  o = .GroundsDoor~ask('2026-12-30T19:00:00Z', what, text); d = .json~new~fromJson(o['body']); d['http'] = o['status']; d['raw'] = o['body']; return d
n: procedure
  use arg z, names; t = 0; do k over names~makeArray(' '); t = t + z[k]~items; end; return t
::requires "RulesCrypto.cls"
::requires "GroundsDoor.cls"
