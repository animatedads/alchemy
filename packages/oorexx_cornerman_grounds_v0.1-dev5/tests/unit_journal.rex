/* unit_journal.rex -- GJ01 to GJ13 of tests/expected.txt, with a store in memory. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
fails = 0; st = .MemoryStore~new; ex = .GroundsWords~examples; t1 = '2027-01-04T09:00:00Z'; t2 = '2027-01-11T09:00:00Z'
/* GJ01 */
z = j(st, t1, 'keep', ex['keep']); w = .json~new~fromJson(.GroundsDoor~ask(t1, 'weigh', ex['weigh'])['body'])
call report 'GJ01', z['http'] = 200 & z['status'] == 'DONE' & z['matter'] == 'refund-4471' & z['version'] = 1 & z['raw']~pos('"version":1,') + z['raw']~pos('"version":1}') > 0 & z['decisions'][1]['status'] == 'FALLS' & z['claims']~items = w['claims']~items & z['kept']~pos('forget') > 0 & z['counts'] = 1, z['raw']
/* GJ02 */
m = j(st, t1, 'matter', '{"matter":"refund-4471"}')
call report 'GJ02', m['status'] == 'DONE' & m['version'] = 1 & m['changed'] == t1 & m['state']['claims'][1]['says']~pos('price rise') > 0 & m['state']['evidence']~items = 3 & m['now']['decisions'][1]['status'] == 'FALLS' & m['history']~items = 1 & m['history'][1]['did'] == 'KEPT' & m['counts'] = 0, m['raw']
/* GJ03: the record turns up a week later */
a = j(st, t2, 'add', ex['add']); m = j(st, t2, 'matter', '{"matter":"refund-4471"}')
b = j(st, t2, 'add', '{"matter":"refund-4471","withdraw":["E4"],"claims":[{"id":"ASKED"}],"decisions":[{"id":"CALL","restsOn":["ASKED"]}]}')
call report 'GJ03', a['status'] == 'DONE' & a['version'] = 2 & a['moved'][1]['id'] == 'TOLD' & a['moved'][1]['from'] == 'DISPUTED' & a['moved'][1]['to'] == 'SETTLED' & a['standAgain'][1] == 'REFUSE' & a['fell']~items = 0 & a['now']['decisions'][1]['status'] == 'STANDS' & m['state']['evidence']~items = 4 & m['version'] = 2 & b['fell'][1] == 'REFUSE' & b['version'] = 3 & b['now']['decisions']~items = 2 & a['counts'] = 1, a['raw'] b['raw']
/* GJ04 */
p = st~puts; x = j(st, t2, 'add', '{"matter":"refund-4471","then":[{"id":"E9","claim":"NOBODY","kind":"SUPPORT","class":"TESTIMONY"}]}'); y = j(st, t2, 'add', '{"matter":"refund-4471","withdraw":["E77"]}'); v = j(st, t2, 'add', '{"matter":"refund-4471"}'); u = j(st, t2, 'add', '{"matter":"none","withdraw":["E1"]}'); m = j(st, t2, 'matter', '{"matter":"refund-4471"}')
call report 'GJ04', x['status'] == 'INVALID' & x['http'] = 422 & y['status'] == 'INVALID' & v['status'] == 'INVALID' & u['status'] == 'NOT_FOUND' & u['http'] = 404 & st~puts = p & m['version'] = 3 & m['state']['evidence']~items = 3, x['raw'] y['raw'] v['raw'] u['raw']
/* GJ05 */
h = m['history']; l = ''; do x over h; l = l x['did']; end; t = .RulesSay~json(h)
do i = 1 to 55; x = j(st, t2, 'add', '{"matter":"refund-4471","then":[{"id":"N'i'","claim":"USED","kind":"SUPPORT","class":"TESTIMONY"}]}'); if i = 30 then x = j(st, t2, 'add', '{"matter":"refund-4471","withdraw":["N1","N2","N3","N4","N5","N6","N7","N8","N9","N10","N11","N12","N13","N14","N15","N16","N17","N18","N19","N20","N21","N22","N23","N24","N25","N26","N27","N28","N29","N30"]}'); end
m2 = j(st, t2, 'matter', '{"matter":"refund-4471"}')
call report 'GJ05', l == ' KEPT ADDED ADDED' & h[2]['came'] = 1 & h[2]['moved'][1] == 'TOLD' & h[2]['standAgain'][1] == 'REFUSE' & h[3]['went'] = 1 & h[3]['fell'][1] == 'REFUSE' & h[3]['newClaims'] = 1 & h[2]['at'] == t2 & t~pos('price rise') = 0 & t~pos('mail log') = 0 & m2['history']~items = 50 & m2['version'] = 59, l t m2['history']~items m2['version']
/* GJ06 */
x = j(st, t2, 'keep', ex['keep']); y = j(st, t2, 'keep', ex['keep']~changeStr('{"matter":"refund-4471",', '{"matter":"refund-4471","replace":true,')); m = j(st, t2, 'matter', '{"matter":"refund-4471"}'); hh = m['history']
call report 'GJ06', x['status'] == 'CONFLICT' & x['http'] = 409 & x['version'] = 59 & y['status'] == 'DONE' & y['version'] = 60 & hh[hh~items]['did'] == 'REPLACED' & m['state']['evidence']~items = 3, x['raw'] y['raw']~left(200)
/* GJ07 */
x = j(st, t1, 'keep', '{"matter":"order-9","claims":[{"id":"A"}],"evidence":[{"id":"E","claim":"A","kind":"SUPPORT","class":"TESTIMONY"}],"decisions":[{"id":"D","restsOn":["A"]},{"id":"D2","restsOn":["A"]}]}'); l = j(st, t2, 'matters', '')
call report 'GJ07', l['matters']~items = 2 & l['matters'][1]['matter'] == 'order-9' & l['matters'][1]['stand'] = 2 & l['matters'][1]['fall'] = 0 & l['matters'][1]['version'] = 1 & l['matters'][1]['changed'] == t1 & l['matters'][2]['matter'] == 'refund-4471' & l['matters'][2]['fall'] = 1 & l['matters'][2]['version'] = 60 & l['limit'] = 200 & l['counts'] = 0, l['raw']
/* GJ08 */
f = j(st, t2, 'forget', '{"matter":"refund-4471"}'); m = j(st, t2, 'matter', '{"matter":"refund-4471"}'); l = j(st, t2, 'matters', '{}'); f2 = j(st, t2, 'forget', '{"matter":"refund-4471"}'); left = ''; do k over st~d~allIndexes; left = left st~d[k]; end; k2 = j(st, t2, 'keep', ex['keep'])
call report 'GJ08', f['status'] == 'DONE' & f['forgotten'] == 1 & m['status'] == 'NOT_FOUND' & l['matters']~items = 1 & f2['status'] == 'NOT_FOUND' & left~pos('price rise') = 0 & left~pos('refund-4471') = 0 & k2['version'] = 1 & f['counts'] = 0, f['raw'] m['raw'] left~left(300)
/* GJ09 */
m = j(st, t2, 'matter', '{"matter":"order-9"}'); l = ''; do n over .array~of('', 'two words', 'a/b', copies('x', 65)); x = j(st, t2, 'matter', '{"matter":"'n'"}'); l = l x['status']; end; x = j(st, t2, 'matter', '{}'); y = j(st, t2, 'keep', '{"matter":"k","claims":[{"id":"A"}],"mood":1}')
call report 'GJ09', m['raw']~pos('TOLD') = 0 & m['raw']~pos('price rise') = 0 & l == ' INVALID INVALID INVALID INVALID' & x['status'] == 'INVALID' & y['status'] == 'INVALID', l m['raw']~left(200) y['raw']
/* GJ10 */
s2 = .MemoryStore~new; do i = 1 to 200; x = j(s2, t1, 'keep', '{"matter":"m'i'","claims":[{"id":"A"}]}'); end; y = j(s2, t1, 'keep', '{"matter":"m201","claims":[{"id":"A"}]}'); v = j(s2, t1, 'keep', '{"matter":"m7","replace":true,"claims":[{"id":"B"}]}'); u = j(s2, t1, 'keep', '{"matter":"big","claims":[{"id":"A","says":"' || copies('x', 66000) || '"}]}')
big = '{"matter":"m1","claims":['; do i = 1 to 120; big = big || '{"id":"C'i'","says":"' || copies('y', 480) || '"},'; end; big = big~left(big~length - 1)']}'; q = j(s2, t1, 'add', big); q2 = j(s2, t1, 'add', big)
call report 'GJ10', x['status'] == 'DONE' & y['status'] == 'LIMIT' & y['why']~pos('200') > 0 & v['status'] == 'DONE' & u['http'] = 422 & q['status'] == 'DONE' & q2['http'] = 422 & j(s2, t1, 'matters', '')['matters']~items = 200, y['raw'] v['raw']~left(100) u['raw'] q['raw']~left(100) q2['raw']~left(200)
/* GJ11 */
x = j(st, t2, 'add', '{"matter":"order-9","expectedVersion":7,"withdraw":["E"]}'); y = j(st, t2, 'add', '{"matter":"order-9","expectedVersion":1,"withdraw":["E"]}'); v = j(st, t2, 'add', '{"matter":"order-9","expectedVersion":"one","withdraw":["E"]}')
call report 'GJ11', x['status'] == 'CONFLICT' & x['http'] = 409 & x['version'] = 1 & y['status'] == 'DONE' & y['version'] = 2 & y['fell']~items = 2 & v['status'] == 'INVALID', x['raw'] y['raw']~left(300) v['raw']
/* GJ12 */
o1 = .GroundsJournal~ask(st, t2, 'keep', '{"matter":"empty","claims":[{"id":"A"}]}'); o2 = .GroundsJournal~ask(st, t2, 'add', '{"matter":"empty","then":[{"id":"E","claim":"A","kind":"SUPPORT","class":"TESTIMONY"}]}'); o3 = .GroundsJournal~ask(st, t2, 'matter', '{"matter":"empty"}'); o4 = .GroundsJournal~ask(st, t2, 'matters', ''); o5 = .GroundsJournal~ask(st, t2, 'forget', '{"matter":"empty"}'); o6 = .GroundsJournal~ask(st, t2, 'keep', 'nonsense')
l = ''; do o over .array~of(o1, o2, o3, o4, o5, o6); l = l .GroundsDoor~decided(o); end
call report 'GJ12', l == ' 0 1 0 0 0 0' & o6['status'] = 400, l
/* GJ13 and the addresses */
w = .json~new~fromJson(.GroundsDoor~words['body']); t = .RulesSay~json(w['fields']['matters']) .RulesSay~json(w['limits'])
x = j(st, t2, 'forget', '{"matter":"refund-4471"}'); r1 = .GroundsJournal~door(st, t2, 'POST', '/api/grounds/matters', '', ''); r2 = .GroundsJournal~door(st, t2, 'POST', '/api/grounds/weigh', '', ex['weigh']); r3 = .GroundsJournal~work(st, t2, 'POST', '/api/groundwork/keep', '', w['examples']['keep']); r4 = .GroundsJournal~work(st, t2, 'POST', '/api/groundwork/add', '', w['examples']['add']); r5 = .GroundsJournal~work(st, t2, 'POST', '/api/groundwork/matter', '', '{}'); r6 = .GroundsJournal~work(st, t2, 'GET', '/api/groundwork/keep', '', ''); r7 = .GroundsJournal~door(st, t2, 'GET', '/api/grounds/words', '', ''); r8 = .GroundsJournal~door(st, t2, 'GET', '/api/grounds/matter', '', '')
call report 'GJ13', t~pos('words of the claims and the sources') > 0 & t~pos('grounds.forget') > 0 & t~pos('200 matters') > 0 & r1['status'] = 200 & r2['status'] = 200 & r3['status'] = 200 & r4['status'] = 200 & r4['said']['standAgain'][1] == 'REFUSE' & r5['status'] = 404 & r6['status'] = 405 & r7['status'] = 200 & r8['status'] = 405, r1['status'] r2['status'] r3['status'] r4['status'] r5['status'] r6['status'] r7['status'] r8['status'] r4['body']~left(200)
if fails = 0 then say 'unit_journal: 13 PASS, 0 FAIL'
exit fails > 0

report: procedure expose fails
  use arg id, ok, detail
  if ok == 1 then say id 'PASS'; else do; fails = fails + 1; say id 'FAIL' detail~string~left(1700); end
  return
j: procedure
  use arg st, now, op, text
  o = .GroundsJournal~ask(st, now, op, text); d = .json~new~fromJson(o['body']); d['http'] = o['status']; d['raw'] = o['body']; d['counts'] = o['counts']; return d
::requires "RulesCrypto.cls"
::requires "GroundsJournal.cls"
::requires "MemoryStore.cls"
