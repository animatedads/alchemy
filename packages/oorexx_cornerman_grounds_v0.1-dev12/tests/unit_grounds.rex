/* unit_grounds.rex -- GR01 to GR18 and GR20 of tests/expected.txt, without the core. Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
fails = 0
/* GR01, GR02 */
z = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY')); c = claim(z, 'C')
call report 'GR01', c['status'] == 'SUPPORTED' & c['maySay'] == 1 & c['settled'] == 0 & c['holds'] == 'TRUE', flat(z)
z = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'STYLOMETRIC')); c = claim(z, 'C')
call report 'GR02', c['status'] == 'HINT' & c['maySay'] == 0 & c['holds'] == 'OPEN', flat(z)
/* GR03 */
z = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY') || ev('E2', 'C', 'REBUT', 'TESTIMONY')); c = claim(z, 'C')
y = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY') || ev('E2', 'C', 'REBUT', 'DOCUMENTARY')); d = claim(y, 'C')
call report 'GR03', c['status'] == 'DISPUTED' & c['maySay'] == 0 & d['status'] == 'REBUTTED' & d['maySay'] == 1 & d['holds'] == 'FALSE', flat(z) flat(y)
/* GR04 */
t = cl('C', ',"settleAt":"DOCUMENTARY"'); do i = 1 to 10; t = t || ev('E'i, 'C', 'SUPPORT', 'TESTIMONY'); end
z = w(t); c = claim(z, 'C'); y = w(t || ev('R', 'C', 'SUPPORT', 'DOCUMENTARY')); d = claim(y, 'C')
call report 'GR04', c['status'] == 'SUPPORTED' & c['settled'] == 0 & d['status'] == 'SETTLED' & d['settled'] == 1, c['status'] d['status']
/* GR05 */
z = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'DOCUMENTARY', ',"binds":"INVOICE"')); c = claim(z, 'C')
y = w(cl('C', ',"accepts":["INVOICE"]') || ev('E1', 'C', 'SUPPORT', 'DOCUMENTARY', ',"binds":"INVOICE"')); d = claim(y, 'C')
call report 'GR05', c['status'] == 'UNDETERMINED' & st(c, 'E1') == 'INELIGIBLE' & c['evidence'][1]['why']~pos('INVOICE') > 0 & d['status'] == 'SUPPORTED' & st(d, 'E1') == 'LIVE', flat(z) flat(y)
/* GR06 */
b = cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY'); l = ''
do k over .array~of('DOCUMENTARY', 'TESTIMONY', 'STYLOMETRIC'); z = w(b || ev('U', 'C', 'UNDERCUT', k, ',"undercuts":"E1"')); c = claim(z, 'C'); l = l st(c, 'E1') c['status']; end
call report 'GR06', l == ' DEFEATED UNDETERMINED DISPUTED DISPUTED LIVE SUPPORTED', l
/* GR07 */
z = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"') || ev('E2', 'C', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"') || ev('E3', 'C', 'REBUT', 'TESTIMONY', ',"source":"Ann"')); c = claim(z, 'C')
call report 'GR07', st(c, 'E1') == 'LIVE' & st(c, 'E2') == 'DUPLICATE' & st(c, 'E3') == 'LIVE', flat(z)
/* GR08 */
b = cl('A', ',"settleAt":"DOCUMENTARY"') || cl('B') || ev('E1', 'A', 'SUPPORT', 'TESTIMONY') || ev('E2', 'B', 'SUPPORT', 'TESTIMONY')
z = w(b || de('D', '"A","B"')); d1 = dec(z, 'D')
y = w(b || ev('E3', 'B', 'REBUT', 'DOCUMENTARY') || de('D', '"A","B"')); d2 = dec(y, 'D')
x = w(b || de('D', '"A","B"', ',"needsSettled":["A"]')); d3 = dec(x, 'D')
v = w(b || ev('E4', 'A', 'SUPPORT', 'DOCUMENTARY') || de('D', '"A","B"', ',"needsSettled":["A"]')); d4 = dec(v, 'D')
call report 'GR08', d1['status'] == 'STANDS' & d2['status'] == 'FALLS' & d2['because']~items = 1 & d2['because'][1]['on'] == 'B' & d2['because'][1]['why']~pos('REBUTTED') > 0 & d3['status'] == 'FALLS' & d3['because'][1]['why']~pos('SETTLED') > 0 & d4['status'] == 'STANDS', flat(z) flat(y) flat(x)
/* GR09 */
b = cl('A') || ev('E1', 'A', 'SUPPORT', 'TESTIMONY')
z = w(b || de('D1', '"A"') || de('D2', '"D1"')); y = w(b || ev('E2', 'A', 'REBUT', 'TESTIMONY') || de('D1', '"A"') || de('D2', '"D1"'))
x = w(b || de('D1', '"A","D2"') || de('D2', '"D1"'))
call report 'GR09', dec(z, 'D2')['status'] == 'STANDS' & dec(y, 'D2')['status'] == 'FALLS' & dec(y, 'D2')['because'][1]['why'] == 'that decision falls' & dec(x, 'D1')['status'] == 'FALLS' & dec(x, 'D2')['status'] == 'FALLS' & dec(x, 'D1')['because'][1]['why']~pos('CYCLE') = 1 & dec(x, 'D2')['because'][1]['why']~pos('CYCLE') = 1, flat(x)
/* GR10: each line of wouldChange is true when it is tried, and no line is there for nothing */
l = ''; n = 0
do b over .array~of(cl('C'), cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY'), cl('C', ',"settleAt":"DOCUMENTARY"') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY'), cl('C', ',"settleAt":"DOCUMENTARY"') || ev('E1', 'C', 'SUPPORT', 'DOCUMENTARY'), -
    cl('C', ',"sayAt":"DOCUMENTARY","settleAt":"PROVENANCE"') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY') || ev('E2', 'C', 'REBUT', 'TESTIMONY'), cl('C') || ev('E1', 'C', 'REBUT', 'PROVENANCE'), -
    cl('C') || ev('E1', 'C', 'SUPPORT', 'DOCUMENTARY') || ev('U', 'C', 'UNDERCUT', 'DOCUMENTARY', ',"undercuts":"E1"'))
  z = w(b); c = claim(z, 'C')
  do x over c['wouldChange']
    n = n + 1; y = w(b || ev('NEW', 'C', x['add'], x['class'])); if claim(y, 'C')['status'] \== x['gives'] | x['gives'] == c['status'] then l = l b x['add'] x['class'] x['gives'] claim(y, 'C')['status']
  end
  /* and what is not in the list changes nothing that the list does not say */
  do k over .array~of('SUPPORT', 'REBUT'); last = c['status']; do t over .array~of('STYLOMETRIC', 'TESTIMONY', 'DOCUMENTARY', 'PROVENANCE')
    y = w(b || ev('NEW', 'C', k, t)); s = claim(y, 'C')['status']; if s \== last then do; last = s; if s \== c['status'] & \listed(c, k, t, s) then l = l 'unlisted' k t s; end
  end; end
end
call report 'GR10', l == '' & n >= 14, n l
/* GR11 */
b = cl('A', ',"settleAt":"DOCUMENTARY"') || cl('B') || ev('E1', 'A', 'SUPPORT', 'DOCUMENTARY') || ev('E2', 'B', 'SUPPORT', 'TESTIMONY') || de('D', '"A","B"', ',"needsSettled":["A"]') || de('TOP', '"D"')
z = w(b); l = ''; n = 0
do id over .array~of('D', 'TOP'); d = dec(z, id); if d['status'] \== 'STANDS' | d['fallsIf']~items \= 2 then l = l id 'shape'
  do f over d['fallsIf']; n = n + 1; y = w(b || ev('NEW', f['claim'], f['add'], f['class'])); if dec(y, id)['status'] \== 'FALLS' then l = l id f['claim'] f['class']; end
end
d = dec(z, 'D'); call report 'GR11', l == '' & n = 4 & d['fallsIf'][1]['claim'] == 'A' & d['fallsIf'][1]['class'] == 'DOCUMENTARY' & d['fallsIf'][2]['class'] == 'TESTIMONY', l flat(z)
/* GR12 */
b = cl('A') || cl('B') || cl('K') || ev('E1', 'A', 'SUPPORT', 'TESTIMONY') || ev('E2', 'B', 'SUPPORT', 'TESTIMONY') || ev('E3', 'B', 'REBUT', 'TESTIMONY') || ev('E5', 'K', 'SUPPORT', 'TESTIMONY') || de('DA', '"A"') || de('DB', '"B"') || de('DK', '"K"')
z = ask('revise', body(b) || ',"then":[' || ev('E4', 'A', 'REBUT', 'DOCUMENTARY')~substr(2)~strip('T', '0A'x) || '],"withdraw":["E3"]}')
m = ''; do x over z['moved']; m = m x['id'] x['from'] x['to']; end
call report 'GR12', z['status'] == 'DONE' & m == ' A SUPPORTED REBUTTED B DISPUTED SUPPORTED' & z['fell']~items = 1 & z['fell'][1] == 'DA' & z['standAgain']~items = 1 & z['standAgain'][1] == 'DB' & z['now']['claims']~items = 3 & z['now']['decisions']~items = 3 & \z~hasIndex('claims'), flat(z)
/* GR13 */
t = '{"claims":[{"id":"A"},{"id":"a"},{"id":"B","colour":"red","settleAt":"SURE"}],"evidence":[{"id":"E1","claim":"A","kind":"SUPPORT","class":"RUMOUR"},{"id":"E2","claim":"Z","kind":"SUPPORT","class":"TESTIMONY"},' || -
    '{"id":"E3","claim":"A","kind":"UNDERCUT","class":"TESTIMONY","undercuts":"E9"},{"id":"E4","claim":"B","kind":"UNDERCUT","class":"TESTIMONY","undercuts":"E1"},{"id":"E4","claim":"B","kind":"SUPPORT","class":"TESTIMONY"},' || -
    '{"id":"E5","claim":"B","kind":"SUPPORT","class":"TESTIMONY","undercuts":"E1"}],"decisions":[{"id":"D","restsOn":["NOBODY"]},{"id":"D2","restsOn":["A"],"needsSettled":["A"]}],"mood":"good"}'
z = ask('weigh', t); f = ''; do x over z['invalid']; f = f x['field']; end
want = 'request.mood claims[3].colour claims[3].settleAt evidence[1].class claims[2].id evidence[5].id evidence[2].claim evidence[3].undercuts evidence[4].undercuts evidence[6].undercuts decisions[1].restsOn[1] decisions[2].needsSettled[1]'
y = ask('weigh', body(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY') || ev('U1', 'C', 'UNDERCUT', 'TESTIMONY', ',"undercuts":"U2"') || ev('U2', 'C', 'UNDERCUT', 'TESTIMONY', ',"undercuts":"U1"')) || '}')
x = ask('weigh', '{}'); v = ask('revise', body(cl('C')) || '}'); u = ask('revise', body(cl('C')) || ',"withdraw":["E7"]}')
call report 'GR13', z['status'] == 'INVALID' & strip(f) == want & \z~hasIndex('claims') & z['http'] = 422 & y['status'] == 'INVALID' & y['invalid'][1]['why']~pos('circle') > 0 & x['status'] == 'INVALID' & v['status'] == 'INVALID' & u['invalid'][1]['field'] == 'withdraw[1]', f '/' flat(y) flat(x) flat(v) flat(u)
/* GR14 */
a = .array~of(ev('E1', 'A', 'SUPPORT', 'TESTIMONY', ',"source":"Ann"'), ev('E2', 'A', 'SUPPORT', 'DOCUMENTARY', ',"source":"Ann"'), ev('E3', 'A', 'REBUT', 'TESTIMONY'), ev('U', 'A', 'UNDERCUT', 'TESTIMONY', ',"undercuts":"E3"'), ev('E4', 'B', 'SUPPORT', 'STYLOMETRIC'))
t1 = cl('A') || cl('B') || a[1] || a[2] || a[3] || a[4] || a[5] || de('D1', '"A","B"') || de('D2', '"A"')
t2 = cl('B') || cl('A') || a[5] || a[4] || a[3] || a[2] || a[1] || de('D2', '"A"') || de('D1', '"B","A"')
z = w(t1); y = w(t2); call report 'GR14', z['mark'] == y['mark'] & z['mark']~length = 26 & z['raw'] == y['raw'], z['mark'] y['mark']
/* GR15 */
t = z['raw'] ask('revise', .GroundsWords~examples['revise'])['raw']; bad = ''
do k over .array~of('likel', 'percent', 'probab', 'score', 'confidence', '%'); p = t~lower~pos(k); do while p > 0; if t~substr(max(1, p - 12), 40)~pos('No likelihood') = 0 then bad = bad k; p = t~lower~pos(k, p + 1); end; end
call report 'GR15', bad == '' & z['noLikelihood'] \== '' & z['classesAsGiven']~pos('Nothing here checks a source') > 0 & z['model']['name']~pos('reasoned_thought') > 0, bad
/* GR16 */
t = ''; do i = 1 to 201; t = t || cl('C'i); end; z1 = w(t)
t = cl('A') || cl('B'); do i = 1 to 61; t = t || ev('E'i, 'A', 'SUPPORT', 'TESTIMONY'); end; z2 = w(t)
t = cl('A'); do i = 1 to 201; t = t || de('D'i, '"A"'); end; z3 = w(t)
z4 = ask('weigh', '{"claims":[{"id":"A","says":"' || copies('x', 66000) || '"}]}')
t = ''; do i = 1 to 20; t = t || cl('C'i); do k = 1 to 50; t = t || ev('E'i'_'k, 'C'i, word('SUPPORT REBUT', k // 2 + 1), 'TESTIMONY'); end; end; call time 'R'; z5 = w(t); secs = time('E')
say 'TIME 1,000 pieces of evidence on 20 claims:' format(secs,, 2) 's'
call report 'GR16', z1['status'] == 'INVALID' & z1['invalid'][1]['why']~pos('200') > 0 & z2['invalid'][1]['why']~pos('60') > 0 & z3['invalid'][1]['why']~pos('200') > 0 & z4['http'] = 422 & z4['detail']~pos('65536') > 0 & z5['status'] == 'DONE' & secs < 60, flat(z1) flat(z2) flat(z3) z4['http'] z5['status'] secs
/* GR17 */
o = .GroundsDoor~words; d = .json~new~fromJson(o['body']); l = ''
do s over .array~of('SETTLED', 'SUPPORTED', 'REBUTTED', 'DISPUTED', 'HINT', 'UNDETERMINED', 'LIVE', 'DEFEATED', 'INELIGIBLE', 'DUPLICATE', 'STANDS', 'FALLS', 'STYLOMETRIC', 'TESTIMONY', 'DOCUMENTARY', 'PROVENANCE', 'SUPPORT', 'REBUT', 'UNDERCUT', 'TRUE', 'FALSE', 'OPEN'); if \d['words']~hasIndex(s) then l = l s; end
n = ''; do f over d['fields']['claim']; n = n f['name']; end; do f over d['fields']['evidence']; n = n f['name']; end; do f over d['fields']['decision']; n = n f['name']; end
z = ask('weigh', d['examples']['weigh']); y = ask('revise', d['examples']['revise'])
call report 'GR17', l == '' & n == ' id says sayAt settleAt accepts id claim kind class source binds undercuts replaces note id says restsOn needsSettled' & z['status'] == 'DONE' & dec(z, 'REFUSE')['status'] == 'FALLS' & y['standAgain'][1] == 'REFUSE' & d['limits']~items >= 5, l n
/* GR18 */
o1 = .GroundsDoor~ask('', 'weigh', body(cl('C')) || '}'); o2 = .GroundsDoor~ask('', 'weigh', body(cl('C') || ev('E', 'C', 'SUPPORT', 'STYLOMETRIC')) || '}'); o3 = .GroundsDoor~ask('', 'weigh', body(cl('C') || de('D', '"C"')) || '}'); o4 = .GroundsDoor~ask('', 'weigh', '{"claims":[]}'); o5 = .GroundsDoor~ask('', 'weigh', 'nonsense')
l = .GroundsDoor~decided(o1) .GroundsDoor~decided(o2) .GroundsDoor~decided(o3) .GroundsDoor~decided(o4) .GroundsDoor~decided(o5) .GroundsDoor~decided(.GroundsDoor~words) o1['status'] o4['status'] o5['status']
call report 'GR18', l == '0 1 1 0 0 0 200 422 400', l
/* GR20 */
z = w(cl('C', ',"settleAt":"STYLOMETRIC"') || ev('E', 'C', 'SUPPORT', 'STYLOMETRIC')); y = w(cl('C', ',"settleAt":"STYLOMETRIC","sayAt":"STYLOMETRIC"') || ev('E', 'C', 'SUPPORT', 'STYLOMETRIC')); x = w(cl('C', ',"settleAt":"TESTIMONY","sayAt":"DOCUMENTARY"'))
call report 'GR20', z['status'] == 'INVALID' & z['invalid'][1]['field'] == 'claims[1].settleAt' & claim(y, 'C')['status'] == 'SETTLED' & claim(y, 'C')['maySay'] == 1 & x['status'] == 'INVALID', flat(z) flat(y) flat(x)
/* GR21: a refused request says what the field takes (from the practice stories of the trial) */
z = ask('weigh', '{"claims":[{"id":"C1","accepts":"The files were copied","settleAt":"DOCUMENTARY"}],"evidence":[{"id":"E1","claim":"C1","kind":"SUPPORT","class":"DOCUMENTARY","binds":"Lists every file"}],"decisions":[{"id":"D1","restsOn":["C1"],"needsSettled":"DOCUMENTARY"}]}'); t = ''; do x over z['invalid']; t = t x['field'] '=' x['why'] '/'; end
y = ask('weigh', '{"claims":[{"id":"C1","settleAt":"DOCUMENTARY"}],"decisions":[{"id":"D1","restsOn":["C1"],"needsSettled":["DOCUMENTARY"]}]}')
call report 'GR21', z['status'] == 'INVALID' & t~pos('goes in says') > 0 & t~pos('ids of claims from restsOn') > 0 & t~pos('such as DELIVERY') > 0 & y['invalid'][1]['why']~pos('not a class') > 0, t y['raw']
/* GR22: the caller lowered the bar itself */
z = w(cl('C', ',"sayAt":"STYLOMETRIC"') || ev('E', 'C', 'SUPPORT', 'STYLOMETRIC') || de('D', '"C"')); y = w(cl('C', ',"sayAt":"STYLOMETRIC"') || ev('E', 'C', 'SUPPORT', 'TESTIMONY')); x = w(cl('C') || ev('E', 'C', 'SUPPORT', 'STYLOMETRIC'))
call report 'GR22', claim(z, 'C')['status'] == 'SUPPORTED' & claim(z, 'C')['caution']~pos('resemblance alone') > 0 & dec(z, 'D')['status'] == 'STANDS' & \claim(y, 'C')~hasIndex('caution') & \claim(x, 'C')~hasIndex('caution'), flat(z) flat(y)
/* GR23: a certificate that does not cover the model, and a new one that does */
b = cl('SAFE') || ev('OLD', 'SAFE', 'SUPPORT', 'DOCUMENTARY') || ev('U', 'SAFE', 'UNDERCUT', 'DOCUMENTARY', ',"undercuts":"OLD"'); z = w(b); y = w(b || ev('NEW', 'SAFE', 'SUPPORT', 'DOCUMENTARY')); c = claim(y, 'SAFE')
x = ask('revise', body(b || ev('NEW', 'SAFE', 'SUPPORT', 'DOCUMENTARY')) || ',"withdraw":["OLD","U"]}'); v = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY') || ev('E2', 'C', 'REBUT', 'TESTIMONY'))
call report 'GR23', claim(z, 'SAFE')['status'] == 'DISPUTED' & \claim(z, 'SAFE')~hasIndex('hint') & c['status'] == 'DISPUTED' & c['heldBackBy']~items = 1 & c['heldBackBy'][1] == 'OLD' & c['without'] == 'SUPPORTED' & c['hint']~pos('withdraw') > 0 & x['now']['claims'][1]['status'] == 'SUPPORTED' & \claim(v, 'C')~hasIndex('hint'), flat(z) flat(y) flat(x)
/* GR24: the kettle. The letter of the test house, and then the new certificate */
k = cl('CERT') || ev('E1', 'CERT', 'SUPPORT', 'DOCUMENTARY') || ev('E2', 'CERT', 'REBUT', 'DOCUMENTARY') || de('SHIP', '"CERT"')
z = w(k || ev('E3', 'CERT', 'SUPPORT', 'DOCUMENTARY')); y = w(k || ev('E3', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["E2"]')); c = claim(y, 'CERT'); e2 = piece(c, 'E2')
call report 'GR24', claim(z, 'CERT')['status'] == 'DISPUTED' & dec(z, 'SHIP')['status'] == 'FALLS' & c['status'] == 'SUPPORTED' & dec(y, 'SHIP')['status'] == 'STANDS' & e2['state'] == 'REPLACED' & e2['by'] == 'E3' & piece(c, 'E1')['state'] == 'LIVE' & piece(c, 'E3')['state'] == 'LIVE' & c['evidence']~items = 3, flat(z) flat(y)
/* GR25 */
l = ''; two = cl('CERT') || cl('B') || ev('E1', 'CERT', 'SUPPORT', 'DOCUMENTARY') || ev('E2', 'CERT', 'REBUT', 'DOCUMENTARY') || ev('F', 'B', 'SUPPORT', 'TESTIMONY')
do q over .array~of(ev('U', 'CERT', 'UNDERCUT', 'DOCUMENTARY', ',"undercuts":"E1","replaces":["E2"]'), ev('N', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["N"]'), ev('N', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["NONE"]'), ev('N', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["F"]'), ev('N', 'CERT', 'SUPPORT', 'TESTIMONY', ',"replaces":["E2"]'), ev('N', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":"E2"'), ev('N', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["M"]') || ev('M', 'CERT', 'REBUT', 'DOCUMENTARY', ',"replaces":["N"]'))
  x = w(two || q); l = l x['status']; if x['status'] == 'INVALID' then l = l || ':' || (x['invalid'][1]['why']~pos('replace') + x['invalid'][1]['why']~pos('takes the place') + x['invalid'][1]['why']~pos('higher class') + x['invalid'][1]['why']~pos('no evidence') + x['invalid'][1]['why']~pos('another claim') + x['invalid'][1]['why']~pos('circle') + x['invalid'][1]['why']~pos('list') > 0)
end
cm = ask('compare', '{"claims":[{"id":"C"}],"a":{"evidence":[{"id":"E1","claim":"C","kind":"SUPPORT","class":"TESTIMONY"},{"id":"E2","claim":"C","kind":"SUPPORT","class":"TESTIMONY","replaces":["E1"]}]},"b":{"evidence":[]}}')
ok = w(two || ev('N', 'CERT', 'SUPPORT', 'PROVENANCE', ',"replaces":["E2"]'))
call report 'GR25', l == ' INVALID:1 INVALID:1 INVALID:1 INVALID:1 INVALID:1 INVALID:1 INVALID:1' & cm['status'] == 'INVALID' & cm['raw']~pos('not for compare') > 0 & ok['http'] = 200 & claim(ok, 'CERT')['status'] == 'SUPPORTED', l cm['raw'] flat(ok)
/* GR26: what undercut the old piece goes with it */
b = cl('SAFE') || ev('OLD', 'SAFE', 'SUPPORT', 'DOCUMENTARY') || ev('U', 'SAFE', 'UNDERCUT', 'DOCUMENTARY', ',"undercuts":"OLD"') || ev('NEW', 'SAFE', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["OLD"]'); z = w(b); c = claim(z, 'SAFE')
call report 'GR26', c['status'] == 'SUPPORTED' & piece(c, 'OLD')['state'] == 'REPLACED' & piece(c, 'U')['state'] == 'MOOT' & piece(c, 'U')['why']~pos('OLD') > 0 & \c~hasIndex('heldBackBy') & c['replaced']~items = 1, flat(z)
/* GR27: a chain */
z = w(cl('C') || ev('A', 'C', 'REBUT', 'TESTIMONY') || ev('B', 'C', 'SUPPORT', 'TESTIMONY', ',"replaces":["A"]') || ev('CC', 'C', 'REBUT', 'DOCUMENTARY', ',"replaces":["B"]')); c = claim(z, 'C')
call report 'GR27', c['status'] == 'REBUTTED' & piece(c, 'A')['state'] == 'REPLACED' & piece(c, 'B')['state'] == 'REPLACED' & piece(c, 'B')['by'] == 'CC' & piece(c, 'CC')['state'] == 'LIVE' & c['strongestAgainst'] == 'DOCUMENTARY' & \c~hasIndex('strongestFor'), flat(z)
/* GR28 */
y = w(k || ev('E3', 'CERT', 'SUPPORT', 'DOCUMENTARY', ',"replaces":["E2"]')); c = claim(y, 'CERT'); z = w(k)
xr = ask('weigh', .GroundsWords~examples['replaces'])
call report 'GR28', dec(xr, 'SHIP')['status'] == 'STANDS' & c['replaced']~items = 1 & c['replaced'][1]['id'] == 'E2' & c['replaced'][1]['by'] == 'E3' & \claim(z, 'CERT')~hasIndex('replaced'), flat(y)
/* GR29 */
z = w(k); c = claim(z, 'CERT'); y = w(cl('SAFE') || ev('OLD', 'SAFE', 'SUPPORT', 'DOCUMENTARY') || ev('U', 'SAFE', 'UNDERCUT', 'DOCUMENTARY', ',"undercuts":"OLD"')); x = w(cl('C') || ev('E1', 'C', 'SUPPORT', 'TESTIMONY') || ev('E2', 'C', 'REBUT', 'DOCUMENTARY'))
call report 'GR29', c['status'] == 'DISPUTED' & c['ifNewer']~pos('replaces') > 0 & \c~hasIndex('hint') & \claim(y, 'SAFE')~hasIndex('ifNewer') & \claim(x, 'C')~hasIndex('ifNewer'), flat(z) flat(y)
/* GR30 */
x = ask('revise', body(k) || ',"then":[{"id":"E3","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","replaces":["E2"]}]}')
call report 'GR30', x['http'] = 200 & x['moved'][1]['id'] == 'CERT' & x['moved'][1]['to'] == 'SUPPORTED' & x['raw']~pos('"standAgain":["SHIP"]') > 0, flat(x)
/* GR31, GR32: the letter of the organiser, kept as somebody's word */
f = cl('SPACE') || ev('E1', 'SPACE', 'SUPPORT', 'DOCUMENTARY') || de('BUILD', '"SPACE"')
x = ask('revise', body(f) || ',"then":[{"id":"L","claim":"SPACE","kind":"REBUT","class":"TESTIMONY"}]}'); y = ask('revise', body(f) || ',"then":[{"id":"L","claim":"SPACE","kind":"REBUT","class":"DOCUMENTARY"}]}')
call report 'GR31', x['http'] = 200 & x['moved']~items = 0 & x['noEffect']~items = 1 & x['noEffect'][1]['id'] == 'L' & x['noEffect'][1]['claim'] == 'SPACE' & \y~hasIndex('noEffect') & y['raw']~pos('"fell":["BUILD"]') > 0 & \w(f)~hasIndex('noEffect'), flat(x) flat(y)
n1 = x['noEffect'][1]; z = ask('revise', body(f || ev('R', 'SPACE', 'REBUT', 'PROVENANCE')) || ',"then":[{"id":"S","claim":"SPACE","kind":"SUPPORT","class":"TESTIMONY"},{"id":"S2","claim":"SPACE","kind":"SUPPORT","class":"DOCUMENTARY","source":"id:E1"}]}')
v = ask('revise', body(f) || ',"then":[{"id":"S","claim":"SPACE","kind":"SUPPORT","class":"DOCUMENTARY"}]}'); zz = ''; do q over z['noEffect']; zz = zz q['id']':'q['why']'|'; end
call report 'GR32', n1['why']~pos('TESTIMONY') > 0 & n1['why']~pos('DOCUMENTARY') > 0 & n1['check']~pos('written message is DOCUMENTARY') > 0 & z['noEffect']~items = 2 & zz~pos('S:it is of class TESTIMONY, and PROVENANCE evidence speaks against') > 0 & v['noEffect'][1]['why']~pos('had this status already: SUPPORTED') > 0 & claim(x['now'], 'SPACE')['status'] == 'SUPPORTED', flat(x) zz flat(v)
if fails = 0 then say 'unit_grounds: 31 PASS, 0 FAIL'
exit fails > 0

report: procedure expose fails
  use arg id, ok, detail
  if ok == 1 then say id 'PASS'; else do; fails = fails + 1; say id 'FAIL' detail~string~left(1500); end
  return
cl: procedure
  use arg id, more = ''; return 'C{"id":"'id'"'more'}' || '0A'x
ev: procedure
  use arg id, claim, kind, class, more = ''; return 'E{"id":"'id'","claim":"'claim'","kind":"'kind'","class":"'class'"'more'}' || '0A'x
de: procedure
  use arg id, on, more = ''; return 'D{"id":"'id'","restsOn":['on']'more'}' || '0A'x
/* the parts in any order become one request without its last brace */
body: procedure
  use arg parts; c = ''; e = ''; d = ''
  do l over parts~makeArray; k = l~left(1); t = l~substr(2); if k == 'C' then c = c','t; else if k == 'E' then e = e','t; else d = d','t; end
  return '{"claims":[' || c~substr(2) || '],"evidence":[' || e~substr(2) || '],"decisions":[' || d~substr(2) || ']'
w: procedure
  use arg parts; return ask('weigh', body(parts) || '}')
ask: procedure
  use arg what, text
  o = .GroundsDoor~ask('2026-12-29T22:00:00Z', what, text); d = .json~new~fromJson(o['body']); d['http'] = o['status']; d['raw'] = o['body']; return d
piece: procedure
  use arg c, id; if c['evidence'] == .nil then return .directory~new; do e over c['evidence']; if e['id'] == id then return e; end; return .directory~new
claim: procedure
  use arg z, id; if z['claims'] == .nil then return .directory~new; do c over z['claims']; if c['id'] == id then return c; end; return .directory~new
dec: procedure
  use arg z, id; if z['decisions'] == .nil then return .directory~new; do c over z['decisions']; if c['id'] == id then return c; end; return .directory~new
st: procedure
  use arg c, id; do e over c['evidence']; if e['id'] == id then return e['state']; end; return '-'
listed: procedure
  use arg c, k, t, s; do x over c['wouldChange']; if x['add'] == k & x['class'] == t & x['gives'] == s then return 1; end; return 0
flat: procedure
  use arg z; if z~hasIndex('raw') then return z['raw']; return '?'
::requires "RulesCrypto.cls"
::requires "GroundsDoor.cls"
