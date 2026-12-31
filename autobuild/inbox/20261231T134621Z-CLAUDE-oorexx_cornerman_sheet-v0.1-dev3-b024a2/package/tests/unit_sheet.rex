/* unit_sheet.rex -- SP01 to SP18 of tests/expected.txt, with stores in memory, without the core.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
fails = 0; st = .MemoryStore~new; ex = .SheetWords~examples; t1 = '2027-01-04T09:00:00Z'; t2 = '2027-01-11T09:00:00Z'; t3 = '2027-01-18T09:00:00Z'
/* SP08, first part: nothing is kept before the company has said how long */
z = s(st, t1, 'keep', ex['keep']); pz = s(st, t1, 'policy', ''); l = ''
do q over .array~of('{}', '{"keepDays":90}', '{"keepDays":0,"countFrom":"LAST_CHANGE"}', '{"keepDays":3651,"countFrom":"LAST_CHANGE"}', '{"keepDays":90,"countFrom":"SOON"}', '{"keepDays":90,"countFrom":"LAST_CHANGE","mood":1}'); l = l s(st, t1, 'policy_put', q)['status']; end
p0 = st~puts; x = s(st, t1, 'policy_put', ex['policy_put']); py = s(st, t1, 'policy', '{}')
call report 'SP08a', z['status'] == 'POLICY_NEEDED' & z['http'] = 422 & z['why']~pos('sheet.policy_put') > 0 & pz['set'] == 0 & l == ' INVALID INVALID INVALID INVALID INVALID INVALID' & p0 = 0 & x['status'] == 'DONE' & py['keepDays'] = 90 & py['countFrom'] == 'LAST_CHANGE' & py['history']~items = 1 & x['counts'] = 0, z['raw'] l x['raw']
/* SP01 */
z = s(st, t1, 'keep', ex['keep'])
call report 'SP01', z['http'] = 200 & z['status'] == 'DONE' & z['version'] = 1 & z['raw']~pos('"version":1}') > 0 & z['facts']~items = 3 & z['facts'][1]['state'] == 'HOLDS' & dec(z, 'PACK')['state'] == 'STANDS' & dec(z, 'INVOICE')['state'] == 'STANDS' & \dec(z, 'SHIP')~hasIndex('because') & z['keptUntil'] == '2027-04-04T09:00:00Z' & z['asGiven']~pos('because the caller said so') > 0 & z['counts'] = 1, z['raw']
k2 = ex['keep']~changeStr('"holds":true},{"id":"STOCK"', '"holds":false},{"id":"STOCK"')~changeStr('order-812', 'order-813'); y = s(st, t1, 'keep', k2)
call report 'SP01b', dec(y, 'PACK')['state'] == 'FALLS' & dec(y, 'PACK')['because']~items = 1 & dec(y, 'PACK')['because'][1] == 'PAID' & dec(y, 'SHIP')['because'][1] == 'PACK' & dec(y, 'INVOICE')['because'][1] == 'SHIP' & y['facts'][1]['state'] == 'OUT', y['raw']
/* SP02 */
k = ex['keep']; l = ''; p0 = st~puts; big = copies('x', 501)
do q over .array~of(k~changeStr('812', 'a')~changeStr('"id":"STOCK"', '"id":"PAID"'), k~changeStr('812', 'b')~changeStr('"needs":["SHIP"]', '"needs":["NONE"]'), k~changeStr('812', 'c')~changeStr('"needs":["PAID","STOCK"]', '"needs":["INVOICE"]'), k~changeStr('812', 'd')~changeStr('"needs":["SHIP"]', '"needs":[]'), k~changeStr('812', 'e')~changeStr('"holds":true},{"id":"STOCK"', '"holds":"yes"},{"id":"STOCK"'), k~changeStr('812', 'f')~changeStr('"matter"', '"mood":1,"matter"'), k~changeStr('812', 'g')~changeStr('the order is paid', big), k~changeStr('812', 'h')~changeStr('"id":"PACK"', '"id":"paid"'), k~changeStr('812', 'i')~changeStr('"says":"pack the order",', '"says":"pack the order","class":"DOCUMENTARY",'), '{"matter":"j","facts":[],"decisions":[]}')
  x = s(st, t1, 'keep', q); l = l x['status']
end
many = ''; do i = 1 to 201; many = many',{"id":"F'i'","holds":true}'; end; x = s(st, t1, 'keep', '{"matter":"k","facts":['many~substr(2)'],"decisions":[{"id":"D","needs":["F1"]}]}'); c = s(st, t1, 'keep', k)
call report 'SP02', l == ' INVALID INVALID INVALID INVALID INVALID INVALID LIMIT INVALID INVALID INVALID' & x['status'] == 'LIMIT' & st~puts = p0 & c['status'] == 'CONFLICT' & c['http'] = 409 & c['version'] = 1, l x['status'] c['raw']
/* SP03 */
a = s(st, t2, 'set', ex['set'])
call report 'SP03', a['http'] = 200 & a['version'] = 2 & a['raw']~pos('"fell":["PACK","SHIP","INVOICE"]') > 0 & a['standAgain']~items = 0 & a['facts'][2]['state'] == 'OUT' & a['facts'][2]['have'] == 'count sheet: none left' & a['facts'][1]['have'] == 'bank statement of 2 May' & a['changed'] == t2 & a['keptUntil'] == '2027-04-11T09:00:00Z' & a['counts'] = 1, a['raw']
b = s(st, t2, 'set', '{"matter":"order-812","expectedVersion":2,"facts":[{"id":"STOCK","holds":true,"by":"delivery note of 6 May"},{"id":"ADDRESS","holds":false,"by":"the customer on the telephone"}]}')
call report 'SP03b', b['version'] = 3 & b['raw']~pos('"standAgain":["PACK"]') > 0 & b['fell']~items = 0 & dec(b, 'SHIP')['because'][1] == 'ADDRESS' & b['facts'][2]['have'] == 'count sheet: none left', b['raw']
/* SP04 */
l = ''; p0 = st~puts
do q over .array~of('{"matter":"order-812","facts":[{"id":"NEW","holds":true,"by":"x"}]}', '{"matter":"order-812","facts":[{"id":"STOCK","holds":true,"by":"x"}],"decisions":[{"id":"PACK","needs":["PAID"]}]}', '{"matter":"order-812","facts":[{"id":"STOCK","holds":true,"by":"x","needs":["PAID"]}]}', '{"matter":"order-812","facts":[{"id":"PACK","holds":true,"by":"x"}]}', '{"matter":"order-812","facts":[{"id":"STOCK","holds":true,"by":"x","says":"other words"}]}', '{"matter":"order-812","facts":[{"id":"STOCK","holds":true}]}', '{"matter":"order-812","facts":[{"id":"STOCK","holds":true,"by":""}]}', '{"matter":"order-812","facts":[{"id":"STOCK","holds":true,"by":"x"},{"id":"STOCK","holds":false,"by":"y"}]}', '{"matter":"order-812","facts":[]}', '{"matter":"order-812","expectedVersion":2,"facts":[{"id":"STOCK","holds":true,"by":"x"}]}', '{"matter":"none","facts":[{"id":"STOCK","holds":true,"by":"x"}]}')
  x = s(st, t2, 'set', q); l = l x['status']
end
r = s(st, t2, 'read', ex['read'])
call report 'SP04', l == ' INVALID INVALID INVALID INVALID INVALID INVALID INVALID INVALID INVALID CONFLICT NOT_FOUND' & st~puts = p0 & r['version'] = 3 & dec(r, 'PACK')['needs']~items = 2 & r['facts'][2]['says'] == 'the goods are in stock', l r['raw']
/* SP05 */
h = r['history']
call report 'SP05', r['http'] = 200 & r['counts'] = 0 & h~items = 3 & h[1]['did'] == 'KEPT' & h[1]['at'] == t1 & h[2]['did'] == 'SET' & h[2]['facts'][1]['id'] == 'STOCK' & h[2]['facts'][1]['to'] == 'OUT' & h[2]['facts'][1]['by'] == 'count sheet of the warehouse of 4 May' & h[3]['facts']~items = 2 & h[3]['facts'][2]['by'] == 'the customer on the telephone' & r['changed'] == t2 & r['asGiven'] \== '', r['raw']
s5 = .MemoryStore~new; x = s(s5, t1, 'policy_put', '{"keepDays":3650,"countFrom":"FIRST_KEPT"}'); x = s(s5, t1, 'keep', ex['keep'])
do i = 1 to 55; x = s(s5, t1, 'set', '{"matter":"order-812","facts":[{"id":"PAID","holds":'word('false true', 1 + i // 2)',"by":"turn 'i'"}]}'); end; r5 = s(s5, t1, 'read', ex['read'])
call report 'SP05b', r5['version'] = 56 & r5['history']~items = 50 & r5['history'][50]['facts'][1]['by'] == 'turn 55' & r5['keptUntil'] == '2037-01-01T09:00:00Z', r5['version'] r5['history']~items r5['keptUntil']
/* SP06 */
m = s(st, t2, 'sheets', '')
call report 'SP06', m['http'] = 200 & m['sheets']~items = 2 & m['sheets'][1]['matter'] == 'order-812' & m['sheets'][1]['version'] = 3 & m['sheets'][1]['stand'] = 1 & m['sheets'][1]['fall'] = 2 & m['sheets'][2]['fall'] = 3 & m['sheets'][1]['keptUntil'] == '2027-04-11T09:00:00Z' & m['limit'] = 200 & m['raw']~pos('the order is paid') = 0, m['raw']
/* SP07 */
f = s(st, t2, 'forget', '{"matter":"order-813"}'); g = s(st, t2, 'read', '{"matter":"order-813"}'); f2 = s(st, t2, 'forget', '{"matter":"order-813"}'); n = s(st, t2, 'keep', k2); left = 0; do kk over st~d~allIndexes; if kk~pos('order-813') > 0 then left = left + 1; end
call report 'SP07', f['forgotten'] == 1 & f['counts'] = 0 & g['status'] == 'NOT_FOUND' & g['http'] = 404 & f2['status'] == 'NOT_FOUND' & n['version'] = 1 & left = 1 & s(st, t2, 'sheets', '')['sheets']~items = 2, f['raw'] g['raw'] n['raw']
/* SP08: the time is over */
late = '2027-04-11T09:00:01Z'; r = s(st, late, 'read', ex['read']); m = s(st, late, 'sheets', ''); r2 = s(st, late, 'read', ex['read']); gone = 0; do kk over st~d~allIndexes; if kk~left(2) == 'S|' then gone = gone + 1; end
s8 = .MemoryStore~new; x = s(s8, t1, 'policy_put', ex['policy_put']); x = s(s8, t1, 'keep', ex['keep']); y = s(s8, t2, 'policy_put', '{"keepDays":3,"countFrom":"FIRST_KEPT"}'); r8 = s(s8, t2, 'read', ex['read']); py = s(s8, t2, 'policy', '')
call report 'SP08', r['status'] == 'NOT_FOUND' & r['why']~pos('keep time') > 0 & m['sheets']~items = 0 & r2['why']~pos('there is no sheet') > 0 & gone = 0 & y['version'] = 2 & r8['status'] == 'NOT_FOUND' & py['history']~items = 2 & py['inWords']~pos('3 days') > 0, r['raw'] m['raw'] r8['raw']
/* SP09: what counts */
s9 = .MemoryStore~new; c = 0; c = c + s(s9, t1, 'keep', ex['keep'])['counts'] + s(s9, t1, 'policy_put', ex['policy_put'])['counts'] + s(s9, t1, 'keep', ex['keep'])['counts'] + s(s9, t1, 'keep', ex['keep'])['counts'] + s(s9, t1, 'set', ex['set'])['counts'] + s(s9, t1, 'set', '{"matter":"order-812","facts":[]}')['counts'] + s(s9, t1, 'read', ex['read'])['counts'] + s(s9, t1, 'sheets', '')['counts'] + s(s9, t1, 'policy', '')['counts'] + s(s9, t1, 'forget', ex['forget'])['counts']
w = .SheetDoor~words; call report 'SP09', c = 2 & w['counts'] = 0 & .SheetDoor~decided(.SheetDoor~ask(.MemoryStore~new, t1, 'keep', ex['keep'])) = 0, c
/* SP10 */
wd = .json~new~fromJson(w['body']); s10 = .MemoryStore~new; l = ''; do q over .array~of('policy_put', 'keep', 'set', 'read', 'forget'); l = l s(s10, t1, q, wd['examples'][q])['status']; end
call report 'SP10', w['status'] = 200 & wd['fields']['change']~items = 5 & wd['limits']~items = 4 & wd['examples']~items = 5 & wd['words']['FALLS'] \== '' & l == ' DONE DONE DONE DONE DONE' & w['body']~pos('grounds plugin') > 0, l w['body']~left(300)
/* SP11 */
o = .MemoryStore~new; x = s(o, t1, 'policy_put', ex['policy_put']); r = s(o, t1, 'read', ex['read']); l = ''
do q over .array~of('nonsense', '[1]', '{"matter":"a","matter":"b"}', '{"matter":"' || copies('x', 65600) || '"}', '{"matter":"has blank"}', '{}'); l = l s(o, t1, 'read', q)['http']; end
call report 'SP11', r['status'] == 'NOT_FOUND' & l == ' 400 400 400 422 422 422' & o~puts = 1, l r['raw']
/* the doors, as a program uses them */
d1 = .SheetDoor~door(s10, t1, 'POST', '/api/sheet/keep', '', ex['keep']); d2 = .SheetDoor~work(s10, t1, 'POST', '/api/sheetwork/read', '', ex['read']); d3 = .SheetDoor~door(s10, t1, 'GET', '/api/sheet/words', '', ''); d4 = .SheetDoor~door(s10, t1, 'GET', '/api/sheet/sheets', '', ''); d5 = .SheetDoor~door(s10, t1, 'POST', '/api/sheet/sheets', 'a=1', ''); d6 = .SheetDoor~work(s10, t1, 'POST', '/api/sheetwork/policy_put', '', ex['policy_put'])
call report 'doors', d1['status'] = 404 & d2['status'] = 404 & d3['status'] = 200 & d4['status'] = 405 & d5['status'] = 400 & d6['status'] = 200, d1['status'] d2['status'] d3['status'] d4['status'] d5['status'] d6['status']
/* SP12 to SP19, dev3: a fact that holds only on a record */
n = .MemoryStore~new; x = s(n, t1, 'policy_put', ex['policy_put'])
kn = '{"matter":"m","facts":[{"id":"PAID","says":"the order is paid","holds":true,"needsRecord":true},{"id":"STOCK","holds":true}],"decisions":[{"id":"SHIP","needs":["PAID","STOCK"]}]}'
k1 = s(n, t1, 'keep', kn); l = ''
do q over .array~of('"yes"', '1', '"true"'); y = s(n, t1, 'keep', kn~changeStr('"matter":"m"', '"matter":"bad"')~changeStr('"needsRecord":true', '"needsRecord":'q)); l = l y['status']; end
call report 'SP12', k1['status'] == 'DONE' & k1['raw']~pos('"needsRecord":true') > 0 & k1['raw']~pos('"needsRecord":false') > 0 & dec(k1, 'SHIP')['state'] == 'STANDS' & l == ' INVALID INVALID INVALID', l k1['raw']
p0 = n~puts; l = ''
do q over .array~of('"yes"', '1'); y = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"STOCK","holds":false,"by":"x","record":'q'}]}'); l = l y['status']; end
call report 'SP13', l == ' INVALID INVALID' & n~puts = p0, l
o = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"PAID","holds":false,"by":"a call"}]}'); p0 = n~puts; l = ''
do q over .array~of('', ',"record":false'); y = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"STOCK","holds":false,"by":"x"},{"id":"PAID","holds":true,"by":"the customer says so"'q'}]}'); l = l y['status']; end
r = s(n, t2, 'read', '{"matter":"m"}')
call report 'SP14a', l == ' INVALID INVALID' & n~puts = p0 & r['version'] = 2 & r['facts'][1]['state'] == 'OUT' & r['facts'][2]['state'] == 'HOLDS' & y['why']~pos('has needsRecord') > 0 & y['why']~pos('record true') > 0 & y['why']~pos('holds false') > 0, l r['raw'] y['raw']
a = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"PAID","holds":true,"by":"bank statement of 3 May","record":true}]}'); p0 = n~puts
b = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"PAID","holds":true,"by":"somebody","have":"a word"}]}'); r = s(n, t2, 'read', '{"matter":"m"}')
call report 'SP14b', a['version'] = 3 & dec(a, 'SHIP')['state'] == 'STANDS' & b['status'] == 'INVALID' & n~puts = p0 & r['facts'][1]['have'] \== 'a word', b['raw']
c = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"STOCK","holds":false,"by":"a word"}]}'); e = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"STOCK","holds":true,"by":"count sheet","record":true}]}')
call report 'SP15', c['status'] == 'DONE' & e['status'] == 'DONE', c['raw'] e['raw']
r = s(n, t2, 'read', '{"matter":"m"}'); h = r['history']
call report 'SP16', h[2]['facts'][1]['record'] == 0 & h[3]['facts'][1]['record'] == 1 & r['raw']~pos('"record":true') > 0 & r['raw']~pos('"record":false') > 0, r['raw']
/* SP17: a sheet as dev2 kept it */
d = .MemoryStore~new; x = s(d, t1, 'policy_put', ex['policy_put']); x = s(d, t1, 'keep', '{"matter":"old","facts":[{"id":"A","holds":false}],"decisions":[{"id":"D","needs":["A"]}]}')
d~put('S|old', d~get('S|old')~string~changeStr(',"needsRecord":false', '')~changeStr('"needsRecord":false,', ''))
gone = (d~get('S|old')~string~pos('needsRecord') = 0); r = s(d, t1, 'read', '{"matter":"old"}'); y = s(d, t2, 'set', '{"matter":"old","facts":[{"id":"A","holds":true,"by":"a word"}]}')
call report 'SP17', gone & r['raw']~pos('"needsRecord":false') > 0 & y['status'] == 'DONE', gone r['raw'] y['raw']
p0 = n~puts; y = s(n, t2, 'set', '{"matter":"m","facts":[{"id":"PAID","holds":false,"by":"x","needsRecord":false}]}')
call report 'SP18', y['status'] == 'INVALID' & n~puts = p0, y['raw']
if fails = 0 then say 'unit_sheet: 25 PASS, 0 FAIL'
exit fails > 0

report: procedure expose fails
  use arg id, ok, detail
  if ok == 1 then say id 'PASS'; else do; fails = fails + 1; say id 'FAIL' detail~string~left(1500); end
  return
s: procedure
  use arg st, now, op, text
  o = .SheetDoor~ask(st, now, op, text); d = .json~new~fromJson(o['body']); d['http'] = o['status']; d['raw'] = o['body']; d['counts'] = o['counts']; return d
dec: procedure
  use arg z, id; if z['decisions'] == .nil then return .directory~new; do c over z['decisions']; if c['id'] == id then return c; end; return .directory~new
::requires "RulesCrypto.cls"
::requires "SheetDoor.cls"
::requires "MemoryStore.cls"
