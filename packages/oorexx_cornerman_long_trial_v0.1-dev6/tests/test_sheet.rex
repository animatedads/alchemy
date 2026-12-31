/* test_sheet.rex -- SH01 to SH06 of SHEET.txt, with stores in memory. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
bad = 0; st = .MemoryStore~new
k = '{"matter":"fair","facts":[{"id":"SPACE","says":"the stand is booked","have":"booking confirmation","holds":true},{"id":"VAN","says":"the van is hired","have":"hire agreement","holds":true},{"id":"DEMO","says":"the unit passed","have":"test sheet","holds":false}],"decisions":[{"id":"BUILD","says":"build the stand","needs":["SPACE","VAN"]},{"id":"SHOW","says":"show the unit","needs":["BUILD","DEMO"]},{"id":"FILM","says":"film it","needs":["SHOW"]}]}'
z = s(st, 'd1', 'keep', k)
call ok 'SH01', z['ok'] & z['version'] = 1 & dec(z, 'BUILD')['state'] == 'STANDS' & dec(z, 'SHOW')['state'] == 'FALLS' & dec(z, 'SHOW')['because']~items = 1 & dec(z, 'SHOW')['because'][1] == 'DEMO' & dec(z, 'FILM')['because'][1] == 'SHOW' & z['facts'][3]['state'] == 'OUT', z['raw']
l = ''; p0 = st~puts
do q over .array~of(k, k~changeStr('"fair"', '"a"')~changeStr('"id":"VAN"', '"id":"SPACE"'), k~changeStr('"fair"', '"b"')~changeStr('"needs":["SHOW"]', '"needs":["NONE"]'), k~changeStr('"fair"', '"c"')~changeStr('"needs":["SPACE","VAN"]', '"needs":["FILM"]'), k~changeStr('"fair"', '"d"')~changeStr('"needs":["SHOW"]', '"needs":[]'), k~changeStr('"fair"', '"e"')~changeStr('"holds":false', '"holds":"no"'))
  x = s(st, 'd1', 'keep', q); l = l x['status']
end
call ok 'SH02', l == ' REFUSED REFUSED REFUSED REFUSED REFUSED REFUSED' & st~puts = p0, l
z = s(st, 'd2', 'set', '{"matter":"fair","facts":[{"id":"DEMO","holds":true,"have":"new test sheet"},{"id":"VAN","holds":false}]}')
call ok 'SH03', z['ok'] & z['version'] = 2 & z['raw']~pos('"fell":["BUILD"]') > 0 & z['raw']~pos('"standAgain":[]') > 0 & z['facts'][3]['have'] == 'new test sheet' & z['facts'][2]['have'] == 'hire agreement' & dec(z, 'SHOW')['because'][1] == 'BUILD', z['raw']
l = ''; p0 = st~puts
do q over .array~of('{"matter":"fair","facts":[{"id":"NEW","holds":true}]}', '{"matter":"fair","facts":[{"id":"VAN","holds":true}],"decisions":[{"id":"BUILD","needs":["SPACE"]}]}', '{"matter":"fair","facts":[{"id":"VAN","holds":true,"needs":["X"]}]}', '{"matter":"fair","facts":[{"id":"BUILD","holds":true}]}', '{"matter":"fair","facts":[{"id":"VAN","says":"other","holds":true}]}', '{"matter":"none","facts":[{"id":"VAN","holds":true}]}')
  x = s(st, 'd3', 'set', q); l = l x['status']
end
r = s(st, 'd3', 'read', '{"matter":"fair"}')
call ok 'SH04', l == ' REFUSED REFUSED REFUSED REFUSED REFUSED REFUSED' & st~puts = p0 & r['version'] = 2 & dec(r, 'BUILD')['needs']~items = 2, l r['raw']
call ok 'SH05', r['ok'] & r['history']~items = 2 & r['history'][1]['did'] == 'KEPT' & r['history'][2]['day'] == 'd2' & r['history'][2]['changed']~items = 2 & \r~hasIndex('fell') & .MatterSheet~falls(st, 'fair') == 'BUILD FILM SHOW', r['raw']
s2 = .MemoryStore~new; x = s(s2, 'd1', 'read', '{"matter":"fair"}'); y = s(s2, 'd1', 'keep', k)
call ok 'SH06', x['status'] == 'REFUSED' & y['ok'] & y['version'] = 1 & s(st, 'd3', 'read', '{"matter":"fair"}')['version'] = 2, x['raw']
/* the bench gives tools that are JSON, and does a call */
b = .SheetBench~new('/tmp/sheet_test_'time('S'), 'd1'); t = .json~new~fromJson(b~tools); o = b~do('sheet_keep', .json~new~fromJson(k))
call ok 'bench', t~items = 3 & t[1]['name'] == 'sheet_keep' & o[1] & o[2]~pos('"STANDS"') > 0, o[2]
say "SHEET" bad "FAIL"; exit bad > 0
ok: procedure expose bad; use arg what, is, more = ""; if is == 1 then say "PASS" what; else do; say "FAIL" what more~string~left(900); bad = bad + 1; end; return
s: procedure
  use arg st, day, op, text
  o = .MatterSheet~ask(st, day, op, .json~new~fromJson(text)); d = .json~new~fromJson(o[2]); d['ok'] = o[1]; d['raw'] = o[2]; return d
dec: procedure
  use arg z, id; do c over z['decisions']; if c['id'] == id then return c; end; return .directory~new
::requires "SheetBench.cls"
::requires "MemoryStore.cls"
