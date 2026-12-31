/* unit_journal.rex -- GJ01 to GJ13 of tests/expected.txt, with a store in memory. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
fails = 0; st = .MemoryStore~new; ex = .GroundsWords~examples; t1 = '2027-01-04T09:00:00Z'; t2 = '2027-01-11T09:00:00Z'
/* GK01: nothing is kept before the company has said how long */
z = j(st, t1, 'keep', ex['keep']); pz = j(st, t1, 'policy', ''); call report 'GK01', z['status'] == 'POLICY_NEEDED' & z['http'] = 422 & z['why']~pos('grounds.policy_put') > 0 & st~puts = 0 & pz['set'] == 0, z['raw'] pz['raw']
/* GK02 */
l = ''; do q over .array~of('{}', '{"keepDays":90}', '{"countFrom":"LAST_CHANGE"}', '{"keepDays":0,"countFrom":"LAST_CHANGE"}', '{"keepDays":3651,"countFrom":"LAST_CHANGE"}', '{"keepDays":1.5,"countFrom":"LAST_CHANGE"}', '{"keepDays":90,"countFrom":"SOON"}', '{"keepDays":90,"countFrom":"LAST_CHANGE","mood":1}'); l = l j(st, t1, 'policy_put', q)['status']; end
p0 = st~puts; x = j(st, t1, 'policy_put', '{"keepDays":3650,"countFrom":"LAST_CHANGE"}'); pz = j(st, t1, 'policy', '{}')
call report 'GK02', l == ' INVALID INVALID INVALID INVALID INVALID INVALID INVALID INVALID' & p0 = 0 & x['status'] == 'DONE' & x['version'] = 1 & pz['set'] == 1 & pz['keepDays'] = 3650 & pz['countFrom'] == 'LAST_CHANGE' & pz['at'] == t1 & pz['history']~items = 1 & pz['raw']~pos('"keepDays":3650') > 0 & x['counts'] = 0, l x['raw'] pz['raw']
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
s2 = .MemoryStore~new; x = j(s2, t1, 'policy_put', '{"keepDays":30,"countFrom":"FIRST_KEPT"}'); do i = 1 to 200; x = j(s2, t1, 'keep', '{"matter":"m'i'","claims":[{"id":"A"}]}'); end; y = j(s2, t1, 'keep', '{"matter":"m201","claims":[{"id":"A"}]}'); v = j(s2, t1, 'keep', '{"matter":"m7","replace":true,"claims":[{"id":"B"}]}'); u = j(s2, t1, 'keep', '{"matter":"big","claims":[{"id":"A","says":"' || copies('x', 66000) || '"}]}')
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
/* GK03 to GK08, with a store of its own. 30 days from the last change */
s3 = .MemoryStore~new; d0 = '2027-01-01T09:00:00Z'; d10 = '2027-01-11T09:00:00Z'; d35 = '2027-02-05T09:00:00Z'; d45 = '2027-02-15T09:00:00Z'
x = j(s3, d0, 'policy_put', '{"keepDays":30,"countFrom":"LAST_CHANGE"}'); k1 = j(s3, d0, 'keep', ex['keep']); k2 = j(s3, d0, 'keep', ex['keep']~changeStr('refund-4471', 'old-one')); a1 = j(s3, d10, 'add', ex['add']); m1 = j(s3, d10, 'matter', '{"matter":"refund-4471"}'); l1 = j(s3, d10, 'matters', '')
call report 'GK03', k1['keptUntil'] == '2027-01-31T09:00:00Z' & a1['keptUntil'] == '2027-02-10T09:00:00Z' & m1['keptUntil'] == '2027-02-10T09:00:00Z' & l1['matters'][1]['matter'] == 'old-one' & l1['matters'][1]['keptUntil'] == '2027-01-31T09:00:00Z' & l1['matters'][2]['keptUntil'] == '2027-02-10T09:00:00Z', k1['keptUntil'] a1['keptUntil'] l1['raw']
/* GK04, GK05: on day 35 old-one is over and refund-4471 is not; asking for one takes the other away too */
m2 = j(s3, d35, 'matter', '{"matter":"refund-4471"}'); left = ''; do k over s3~d~allIndexes; left = left k; end; m3 = j(s3, d35, 'matter', '{"matter":"old-one"}'); l2 = j(s3, d35, 'matters', '')
m4 = j(s3, d45, 'matter', '{"matter":"refund-4471"}'); m5 = j(s3, d45, 'matter', '{"matter":"refund-4471"}'); a5 = j(s3, d45, 'add', ex['add']); all = ''; do k over s3~d~allIndexes; all = all k '=' s3~d[k]; end
call report 'GK04', m2['status'] == 'DONE' & m4['status'] == 'NOT_FOUND' & m4['http'] = 404 & m4['why']~pos('keep time') > 0 & m5['why']~pos('there is no matter') > 0 & a5['status'] == 'NOT_FOUND' & all~pos('price rise') = 0 & all~pos('refund-4471') = 0 & all~pos('M|') = 0, m4['raw'] m5['raw'] all~left(300)
call report 'GK05', left~pos('M|old-one') = 0 & left~pos('M|refund-4471') > 0 & m3['status'] == 'NOT_FOUND' & l2['matters']~items = 1, left l2['raw']
/* GK06 */
s4 = .MemoryStore~new; x = j(s4, d0, 'policy_put', '{"keepDays":30,"countFrom":"LAST_CHANGE"}'); x = j(s4, d0, 'keep', ex['keep']); y = j(s4, d10, 'policy_put', '{"keepDays":5,"countFrom":"LAST_CHANGE"}'); m6 = j(s4, d10, 'matter', '{"matter":"refund-4471"}')
x = j(s4, d10, 'keep', ex['keep']); y2 = j(s4, d10, 'policy_put', '{"keepDays":100,"countFrom":"LAST_CHANGE"}'); m7 = j(s4, d45, 'matter', '{"matter":"refund-4471"}')
call report 'GK06', y['version'] = 2 & m6['status'] == 'NOT_FOUND' & x['version'] = 1 & m7['status'] == 'DONE' & m7['keptUntil'] == '2027-04-21T09:00:00Z', y['raw'] m6['raw'] m7['raw']~left(200)
/* GK07 */
s5 = .MemoryStore~new; x = j(s5, d0, 'policy_put', '{"keepDays":30,"countFrom":"FIRST_KEPT"}'); k = j(s5, d0, 'keep', ex['keep']); a = j(s5, d10, 'add', ex['add']); r = j(s5, d10, 'keep', ex['keep']~changeStr('{"matter":"refund-4471",', '{"matter":"refund-4471","replace":true,')); g1 = j(s5, d35, 'matter', '{"matter":"refund-4471"}'); f = j(s5, d10, 'keep', ex['keep']); x = j(s5, d10, 'forget', '{"matter":"refund-4471"}'); k9 = j(s5, d10, 'keep', ex['keep'])
call report 'GK07', k['keptUntil'] == '2027-01-31T09:00:00Z' & a['keptUntil'] == '2027-01-31T09:00:00Z' & r['keptUntil'] == '2027-01-31T09:00:00Z' & g1['status'] == 'NOT_FOUND' & k9['keptUntil'] == '2027-02-10T09:00:00Z' & k9['version'] = 1, k['keptUntil'] a['keptUntil'] r['keptUntil'] g1['raw'] k9['keptUntil']
/* GK08, GK09 */
do i = 1 to 55; x = j(s5, d10, 'policy_put', '{"keepDays":'i + 40',"countFrom":"FIRST_KEPT"}'); end; pz = j(s5, d10, 'policy', ''); h = pz['history']
o1 = .GroundsJournal~ask(s5, d10, 'policy_put', '{"keepDays":50,"countFrom":"FIRST_KEPT"}'); o2 = .GroundsJournal~ask(s5, d10, 'policy', ''); r1 = .GroundsJournal~door(s5, d10, 'POST', '/api/grounds/policy', '', ''); r2 = .GroundsJournal~work(s5, d10, 'POST', '/api/groundwork/policy_put', '', '{"keepDays":50,"countFrom":"FIRST_KEPT"}'); r3 = .GroundsJournal~work(s5, d10, 'POST', '/api/groundwork/policy', '', '')
call report 'GK08', pz['version'] = 56 & h~items = 50 & h[50]['version'] = 56 & h[50]['keepDays'] = 95 & h[1]['version'] = 7 & h[50]['at'] == d10 & pz['inWords']~pos('95 days from the day it was first kept') > 0, pz['raw']~left(300)
call report 'GK09', .GroundsDoor~decided(o1) = 0 & .GroundsDoor~decided(o2) = 0 & r1['status'] = 200 & r2['status'] = 200 & r3['status'] = 404 & wordpos('policy_put', .GroundsJournal~writes) > 0 & wordpos('policy', .GroundsJournal~writes) = 0, r1['status'] r2['status'] r3['status']
/* GK10 */
z = .json~new~fromJson(.GroundsDoor~ask(d0, 'weigh', ex['weigh'])['body']); call report 'GK10', z['model']['name'] == 'oorexx_reasoned_thought v0.2-dev7' & .EvidenceCombiner~new~evaluate(.Proposition~new("C", "", "STYLOMETRIC", "TESTIMONY"))["derivationVersion"] == 'ordinal-evidence-combiner/0.3.1', z['model']['name']
/* GJ14 to GJ16: the kettle, kept */
s2 = .MemoryStore~new; x = j(s2, t1, 'policy_put', '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
x = j(s2, t1, 'keep', '{"matter":"kettle","claims":[{"id":"CERT"}],"evidence":[{"id":"E1","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 5 January"}],"decisions":[{"id":"SHIP","restsOn":["CERT"]},{"id":"LIST","restsOn":["SHIP"]}]}')
a1 = j(s2, t1, 'add', '{"matter":"kettle","then":[{"id":"E2","claim":"CERT","kind":"REBUT","class":"DOCUMENTARY","source":"letter of the test house"}]}')
a2 = j(s2, t2, 'add', '{"matter":"kettle","then":[{"id":"E3","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 9 January","replaces":["E2"]}]}'); m = j(s2, t2, 'matter', '{"matter":"kettle"}'); e2 = ''
do e over m['now']['claims'][1]['evidence']; if e['id'] == 'E2' then e2 = e['state'] e['by']; end
call report 'GJ14', a1['fell']~items = 2 & a2['http'] = 200 & a2['moved'][1]['to'] == 'SUPPORTED' & a2['standAgain']~items = 2 & a2['fell']~items = 0 & m['state']['evidence']~items = 3 & e2 == 'REPLACED E3' & m['history'][3]['replaced'] = 1 & m['history'][2]['replaced'] = 0 & m['raw']~pos('"replaced":1') > 0, a2['raw'] m['raw']
a3 = j(s2, t2, 'add', '{"matter":"kettle","withdraw":["E3"]}'); m = j(s2, t2, 'matter', '{"matter":"kettle"}')
call report 'GJ15', a3['http'] = 200 & a3['moved'][1]['to'] == 'DISPUTED' & a3['fell']~items = 2 & m['state']['evidence']~items = 2 & m['now']['claims'][1]['ifNewer']~pos('replaces') > 0, a3['raw']
a4 = j(s2, t2, 'add', '{"matter":"kettle","then":[{"id":"E4","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 9 January","replaces":["E2"]}]}'); a5 = j(s2, t2, 'add', '{"matter":"kettle","withdraw":["E2"]}'); m = j(s2, t2, 'matter', '{"matter":"kettle"}')
call report 'GJ16', a4['standAgain']~items = 2 & a5['http'] = 200 & a5['moved']~items = 0 & a5['fell']~items = 0 & m['state']['evidence']~items = 2 & m['raw']~pos('"replaces"') = 0 & m['now']['decisions'][1]['status'] == 'STANDS' & m['version'] = 6, a5['raw'] m['raw']
/* GJ17 to GJ19: the stand at the fair */
s3 = .MemoryStore~new; x = j(s3, t1, 'policy_put', '{"keepDays":90,"countFrom":"LAST_CHANGE"}')
x = j(s3, t1, 'keep', '{"matter":"fair","claims":[{"id":"SPACE","says":"stand B14 is booked"}],"evidence":[{"id":"E1","claim":"SPACE","kind":"SUPPORT","class":"DOCUMENTARY","source":"booking confirmation"}],"decisions":[{"id":"BUILD","says":"build the stand","restsOn":["SPACE"]}]}')
a1 = j(s3, t1, 'add', '{"matter":"fair","then":[{"id":"L","claim":"SPACE","kind":"REBUT","class":"TESTIMONY","source":"message of the organiser"}]}')
call report 'GJ17', a1['http'] = 200 & a1['fell']~items = 0 & a1['noEffect']~items = 1 & a1['noEffect'][1]['id'] == 'L' & a1['noEffect'][1]['why']~pos('DOCUMENTARY') > 0, a1['raw']
p0 = s3~puts; l = ''; do q over .array~of('{"matter":"fair","reword":[{"id":"NONE","says":"x"}]}', '{"matter":"fair","reword":[{"id":"SPACE"}]}', '{"matter":"fair","reword":[{"id":"SPACE","says":""}]}', '{"matter":"fair","reword":["SPACE"]}', '{"matter":"fair","reword":[{"id":"SPACE","says":"a","mood":1}]}', '{"matter":"fair","reword":[{"id":"SPACE","says":"a"},{"id":"SPACE","says":"b"}]}'); l = l j(s3, t2, 'add', q)['status']; end
p1 = s3~puts; a2 = j(s3, t2, 'add', '{"matter":"fair","reword":[{"id":"SPACE","says":"our stand space at the fair is booked"},{"id":"BUILD","says":"build the stand on 11 March"}]}'); m = j(s3, t2, 'matter', '{"matter":"fair"}')
call report 'GJ18', l == ' INVALID INVALID INVALID INVALID INVALID INVALID' & p1 = p0 & a2['http'] = 200 & a2['version'] = 3 & a2['moved']~items = 0 & a2['fell']~items = 0 & m['state']['claims'][1]['says'] == 'our stand space at the fair is booked' & m['state']['decisions'][1]['says'] == 'build the stand on 11 March' & m['state']['evidence']~items = 2 & m['now']['decisions'][1]['status'] == 'STANDS', l p0 p1 a2['raw'] m['raw']
call report 'GJ19', m['history'][3]['reworded'] = 2 & m['history'][2]['reworded'] = 0 & m['raw']~pos('"reworded":2') > 0 & m['raw']~pos('B14') = 0, m['raw']
/* GJ20: evidence as another name for then */
s4 = .MemoryStore~new; s5 = .MemoryStore~new; kk = '{"matter":"k","claims":[{"id":"C"}],"evidence":[{"id":"E1","claim":"C","kind":"REBUT","class":"DOCUMENTARY"}],"decisions":[{"id":"D","restsOn":["C"]}]}'; nw = '[{"id":"E2","claim":"C","kind":"SUPPORT","class":"PROVENANCE"}]'
do q over .array~of(s4, s5); x = j(q, t1, 'policy_put', '{"keepDays":90,"countFrom":"LAST_CHANGE"}'); x = j(q, t1, 'keep', kk); end
a1 = j(s4, t2, 'add', '{"matter":"k","evidence":'nw'}'); a2 = j(s5, t2, 'add', '{"matter":"k","then":'nw'}'); p0 = s4~puts; a3 = j(s4, t2, 'add', '{"matter":"k","evidence":'nw',"then":'nw'}'); m4 = j(s4, t2, 'matter', '{"matter":"k"}'); m5 = j(s5, t2, 'matter', '{"matter":"k"}')
call report 'GJ20', a1['http'] = 200 & a1['raw'] == a2['raw'] & a1['standAgain'][1] == 'D' & a3['status'] == 'INVALID' & a3['why']~pos('not in both') > 0 & s4~puts = p0 & m4['raw'] == m5['raw'] & m4['state']['evidence']~items = 2 & m4['history'][2]['came'] = 1, a1['raw'] a3['raw']
/* GJ21 */
lim = .GroundsWords~limits; mt = .stream~new('cornerman.plugin.json')~~open('read'); mtext = mt~charIn(1, mt~chars); mt~close
call report 'GJ21', lim[1]~pos('sheet plugin') > 0 & mtext~pos('sheet.keep of the sheet plugin') > 0 & mtext~pos('use sheet.set') > 0, lim[1]
if fails = 0 then say 'unit_journal: 31 PASS, 0 FAIL'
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
