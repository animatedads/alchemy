/* unit_core.rex -- the rules plugin in the REAL Cornerman core (oorexx_cornerman
 *  v0.1-dev34, by the Cornerman chat): the signed plugins.book, the manifest and
 *  source checks, OAuth, roles, the gateway and the plugin guard. BR24, BR25.
 *  The node set-up and its small helpers are Teach's tests/unit_core.rex, which
 *  follows Cornerman's own tests/unit_plugins.rex.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
 *  rexx tests/with_crypto.rex <rules>/tests/unit_core.rex WORKDIR HOLDPKG BRIDGE RULESPKG CORNERMANPKG */
parse arg work holdDir bridge rulesDir here
sep = .File~separator
if right(work, 1) \= sep then work = work || sep
.environment~put(work, 'RULES.TEST.WORK')
if right(holdDir, 1) \= sep then holdDir = holdDir || sep
if right(rulesDir, 1) \= sep then rulesDir = rulesDir || sep
if right(here, 1) \= sep then here = here || sep
numeric digits 20
RES = 'https://cornerman.rasenfalcon.com/mcp'
CID = 'https://client.example.com/oauth/cornerman-client.json'; RURI = 'https://client.example.com/callback'
verifier = 'v' || copies('A1b2C3d4', 6)
later = .DateTime~new~ticks + 30 * 86400

keys = work || 'keys'
call mkdir keys
do k over .array~of('statement', 'transfer', 'oauth')
  x = .ShKeyVault~writeMasterFile(keys || sep || k || '.key')
end
pdir = work || 'policies'
call mkdir pdir
call writeLines pdir || sep || 'zz.policy', .array~of('ID=zz', 'COMPANY=ZZ Clinic Ltd', 'VERSION=1', 'DOMAINS=zz.example', 'SUMMARIES=NONE')
clients = .array~of('ENDPOINT RECIPIENT:CLIENT:client.example.com US' later 'test client')

cfg = config('tc', 'role=MAIN epoch=1 main=newyork1', 'newyork1', 'US', pdir)
zkey = .CmTestZones~write(cfg~SECRETS, 'newyork1', 'US', clients)
/* the plugin folder: the manifest and the files it pins, nothing else */
pdest = cfg~PLUGINS || sep || 'rules'
call mkdir pdest
mtext = fileText(rulesDir || 'cornerman.plugin.json')
mj = .json~fromJson(mtext)
call copyFile rulesDir || 'cornerman.plugin.json', pdest
do f over mj['package']['files']
  call copyFile rulesDir || f['path'], pdest
end
lines = .array~of('CORNERMAN-PLUGIN-BOOK 1', 'PLUGIN id=rules version=' || mj['version'] 'manifest=' || .SHA256~new(mtext)~digest~lower 'dir=rules default=ON')
call charout cfg~SECRETS || sep || 'plugins.book', .CmPluginBook~signText(lines, zkey)
call charout cfg~SECRETS || sep || 'plugins.book'

mailer = .ShRecordedMailer~new
transport = .ShRecordedTransport~new
clock = .ShClock~new
clock~fixed = .DateTime~new(2026, 12, 23, 21, 0, 0)
fetch = .RecordedFetcher~new
fetch~put(CID, 200, '{"client_id":"' || CID || '","client_name":"Test Client","redirect_uris":["' || RURI || '"],"grant_types":["authorization_code","refresh_token"],"response_types":["code"],"token_endpoint_auth_method":"none"}')
pl = .ShCornerman~new(cfg, mailer, transport, clock)
pl~oauth~fetcher = fetch
au = pl~authority
reg = pl~plugins

mf = .CmPluginManifest~new(pdest || sep || 'cornerman.plugin.json')
st = stateOf(pl, 'rules')
if st[1] \== 'AVAILABLE' then do
  say 'BR24 FAIL the plugin did not load:' mf~problem st[1] st[2]; say 'BR25 FAIL the plugin did not load'; exit 0
end
tomSid = signIn(pl, mailer, 'tom@example.test'); tom = pl~signin~resolve(tomSid)
annSid = signIn(pl, mailer, 'ann@zz.example'); ann = pl~signin~resolve(annSid)
ritaSid = signIn(pl, mailer, 'rita@example.test'); rita = pl~signin~resolve(ritaSid)
x = au~revokeUser(rita~ACCOUNT)
x = au~bindUser(rita~ACCOUNT, rita~TENANT, .CmRoles~READONLY)
tomAt = token(pl, tomSid, CID, RURI, RES)
annAt = token(pl, annSid, CID, RURI, RES)
ritaAt = token(pl, ritaSid, CID, RURI, RES)
errors = .array~new


loan = '{"endpoint":"loan","version":"1","fields":[{"name":"age","type":"NUMBER","min":0,"max":120,"whole":true},{"name":"country","type":"STRING","values":["UK","IE","FR"]}],"outputs":[{"name":"decision","type":"STRING","values":["REJECT","REFER","APPROVE"],"combine":"SEVEREST"},{"name":"rate","type":"NUMBER"}],"rules":[{"id":"t","language":"DECISION-TABLE","output":"decision","definition":"age | country || decision\n< 18 | - || \"REJECT\"\n>= 18 | \"UK\",\"IE\" || \"APPROVE\""},{"id":"f","language":"FEEL","output":"decision","definition":"if age > 75 then \"REFER\" else \"NONE\""},{"id":"r","language":"FEEL","output":"rate","definition":"age / 10 + 1"}]}'
bad = ''

/* the first seven tools, as in dev1: the tools a user and a read-only user are shown */
tn = first(pl~mcpTools(hdr(tomAt))); rn = first(pl~mcpTools(hdr(ritaAt)))
if tn \== ' rules.check rules.convert_dmn rules.decide rules.languages rules.list rules.publish rules.select' then bad = bad 'tools:' tn
if rn \== ' rules.check rules.convert_dmn rules.decide rules.languages rules.list rules.select' then bad = bad 'read-only tools:' rn

/* check, publish, decide, select, list, languages, convert */
c1 = body(pl~mcpToolCall('rules.check', jargs('declaration', loan), hdr(tomAt)))
if c1['status'] \== 'COMPATIBLE_WITH_GAPS' then bad = bad 'check:' flat(c1)
p1 = body(pl~mcpToolCall('rules.publish', jargs('declaration', loan), hdr(tomAt)))
if \p1~hasIndex('published') then do; say 'BR25 FAIL publish:' flat(p1) 'check:' flat(c1) 'tools:' tn '/' rn; exit 0; end
if p1['published']~value then bad = bad 'published with gaps not accepted'
a = jargs('declaration', loan); a['accept_gaps'] = .JSONBoolean~true
p2 = body(pl~mcpToolCall('rules.publish', a, hdr(tomAt)))
if \p2['published']~value then bad = bad 'not published:' flat(p2)
d1 = pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(tomAt)); t1 = flatv(d1)
if t1~pos('"value":"APPROVE"') = 0 | t1~pos('"value":4}') + t1~pos('"value":4,') = 0 then bad = bad 'decide:' t1
if t1~pos(p2['digest']) = 0 then bad = bad 'no digest'
d2 = body(pl~mcpToolCall('rules.decide', jargs('facts', '{"age":30,"country":"FR"}'), hdr(tomAt)))
if d2['status'] \== 'GAP' | d2['endpoint'] \== 'loan' then bad = bad 'gap:' flat(d2)
d3 = body(pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"country":"UK"}'), hdr(tomAt)))
if d3['status'] \== 'CLARIFY' then bad = bad 'clarify:' flat(d3)
s1 = body(pl~mcpToolCall('rules.select', jargs('endpoint', 'loan', 'facts', '{"age":30}'), hdr(tomAt)))
if s1['rules']~items \= 3 then bad = bad 'select:' flat(s1)
l1 = body(pl~mcpToolCall('rules.list', jargs(), hdr(tomAt)))
if l1['endpoints']~items \= 1 then bad = bad 'list:' flat(l1)
w1 = body(pl~mcpToolCall('rules.words', jargs(), hdr(tomAt))); call report 'WD07', w1['fields']['parameter']~hasIndex('whole') & w1['example']~items = 8, .CmJson~canon(w1)~left(300)
g1 = body(pl~mcpToolCall('rules.languages', jargs(), hdr(tomAt)))
if g1['languages']~items \= 6 then bad = bad 'languages:' flat(g1)
v1 = pl~mcpToolCall('rules.convert_dmn', jargs('model', '<definitions name="m"><inputData name="a"><variable typeRef="number"/></inputData><decision name="d" id="d"><variable typeRef="string"/><decisionTable><input><inputExpression><text>a</text></inputExpression></input><output/><rule><inputEntry><text>&gt;1</text></inputEntry><outputEntry><text>"X"</text></outputEntry></rule></decisionTable></decision></definitions>', 'endpoint', 'm', 'version', '1'), hdr(tomAt))
if isError(v1) then bad = bad 'convert:' flatv(v1)
else do; v2 = body(pl~mcpToolCall('rules.decide', jargs('declaration', body(v1)['text'], 'facts', '{"a":5}'), hdr(tomAt))); if v2['outputs']['d']['value'] \== 'X' then bad = bad 'converted:' flat(v2); end
/* what the core or the plugin must refuse */
codes = ''
do b over .array~of(pl~mcpToolCall('rules.check', jargs('declaration', 'not json'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('facts', '[1]', 'endpoint', 'loan'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{}', 'x', '1'), hdr(tomAt)), pl~mcpToolCall('rules.decide', jargs('endpoint', 'other', 'facts', '{}'), hdr(tomAt)), pl~mcpToolCall('rules.publish', jargs('declaration', loan~changeStr('"REFER\"', '"REJECT\"')), hdr(tomAt)))
  codes = codes errCode(b)
end
if codes \== ' INVALID_ARGUMENT INVALID_ARGUMENT INVALID_ARGUMENT INVALID_ARGUMENT NOT_FOUND CONFLICT' then bad = bad 'codes:' codes
w1 = pl~mcpToolCall('rules.publish', jargs('declaration', loan), hdr(ritaAt))
if errCode(w1) == '' then bad = bad 'a read-only user published'
if reg~guardRefusals \= 0 then bad = bad 'guard refusals' reg~guardRefusals

/* ---- BR24: another customer ---- */
ann1 = body(pl~mcpToolCall('rules.list', jargs(), hdr(annAt)))
ann2 = pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(annAt))
ann3 = body(pl~mcpToolCall('rules.decide', jargs('facts', '{"age":30,"country":"UK"}'), hdr(annAt)))
hers = loan~changeStr('APPROVE', 'ACCEPTED'); a = jargs('declaration', hers); a['accept_gaps'] = .JSONBoolean~true
ann4 = body(pl~mcpToolCall('rules.publish', a, hdr(annAt)))
ann5 = flatv(pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(annAt)))
tom5 = flatv(pl~mcpToolCall('rules.decide', jargs('endpoint', 'loan', 'facts', '{"age":30,"country":"UK"}'), hdr(tomAt)))
ok = tom~TENANT \== ann~TENANT & ann1['endpoints']~items = 0 & errCode(ann2) == 'NOT_FOUND' & ann3['status'] == 'NO_ENDPOINT' & ann4['published']~value
ok = ok & ann5~pos('"value":"ACCEPTED"') > 0 & tom5~pos('"value":"APPROVE"') > 0
call report 'BR24', ok, flat(ann1) errCode(ann2) flat(ann3) flat(ann4) ann5~left(300)

/* ---- DP27, MC01, MC02: endpoints, groups, releases, in the core ---- */
bad2 = ''; T0 = time('E')
do q over .array~of(.array~of('rules.rule_put', 'group', 'src', 'rule', '{"id":"now","rule":"code -> git"}', 'reason', 'today', 'agent', 'claude'), .array~of('rules.rule_put', 'group', 'src', 'rule', '{"id":"sf","from":"2026-12-30","rule":"if project(\"sourceforge migration\").state = \"ready\" and project(\"sourceforge migration\").blockers = .false then code -> sourceforge"}'), .array~of('rules.endpoint_put', 'definition', '{"endpoint":"SourceControlLocation","groups":["src"],"returns":[{"name":"code","type":"STRING","values":["git","sourceforge"]}],"lookups":{"project":{"from":{"kind":"NOTED"},"gives":{"state":{"answer":"CHOICE","values":["running","ready"],"ifNoAnswer":"running"},"blockers":{"answer":"YESNO","ifNoAnswer":true}}}}}'), .array~of('rules.release', 'endpoint', 'SourceControlLocation'), .array~of('rules.promote', 'endpoint', 'SourceControlLocation', 'to', 'live'), .array~of('rules.promote', 'endpoint', 'SourceControlLocation', 'to', 'prod'), .array~of('rules.note', 'lookup', 'project', 'of', 'sourceforge migration', 'says', '{"state":"ready","blockers":false}'), .array~of('rules.branch', 'group', 'src', 'name', 'try'), .array~of('rules.task_put', 'task', '{"id":"t","on":"2026-12-23","instruction":"look","whenYes":{"group":"src","rule":{"id":"z","rule":"code -> git"}}}'), .array~of('rules.task_report', 'task', 't', 'outcome', 'NO', 'evidence', 'not yet'))
  r = pl~mcpToolCall(q[1], many(q), hdr(tomAt)); if isError(r) then bad2 = bad2 q[1] flatv(r)
  /* MC01: the same by a requesting agent */
  w = pl~mcpToolCall(q[1], many(q), hdr(ritaAt)); if errCode(w) == '' then bad2 = bad2 'a read-only account did' q[1]
end
rita1 = body(pl~mcpToolCall('rules.call', jargs('endpoint', 'SourceControlLocation'), hdr(ritaAt))); rita2 = body(pl~mcpToolCall('rules.call', jargs('endpoint', 'SourceControlLocation', 'as_of', '2026-12-30'), hdr(ritaAt))); rita3 = body(pl~mcpToolCall('rules.describe', jargs('endpoint', 'SourceControlLocation'), hdr(ritaAt)))
rl = pl~mcpTools(hdr(ritaAt)); seen = ''; do t over rl['tools']; if t['name']~left(6) == 'rules.' then if wordpos(t['name']~substr(7), 'rule_put rule_remove branch merge endpoint_put release promote rollback note task_put task_report publish') > 0 then seen = seen t['name']; end
own = pl~mcpToolCall('rules.call', jargs('endpoint', 'SourceControlLocation'), hdr(tomAt))
/* rita is in tom's company or not: either she gets the answer, or she has her own empty library */
if rita~TENANT == tom~TENANT then ok1 = rita1['result']['code'] == 'git' & rita2['result']['code'] == 'sourceforge' & rita3['returns']~items = 1; else ok1 = rita1['code'] == 'NOT_FOUND'
call report 'MC01', bad2 == '' & seen == '' & ok1, bad2 seen flat(rita1) flat(rita2)
h = body(pl~mcpToolCall('rules.history', jargs('group', 'src'), hdr(tomAt))); by1 = h['history'][1]['by']; by2 = h['history'][2]['by']
call report 'MC02', by1 == tom~ACCOUNT || ', through claude' & by2 == tom~ACCOUNT & h['chain']['state'] == 'INTACT', by1 '/' by2 tom~ACCOUNT flat(h)
x1 = pl~mcpToolCall('rules.call', jargs('endpoint', 'SourceControlLocation'), hdr(annAt)); x2 = body(pl~mcpToolCall('rules.groups', jargs(), hdr(annAt))); x3 = body(pl~mcpToolCall('rules.endpoints', jargs(), hdr(annAt))); x4 = body(pl~mcpToolCall('rules.tasks', jargs(), hdr(annAt))); x5 = pl~mcpToolCall('rules.coverage', jargs('endpoint', 'SourceControlLocation'), hdr(annAt)); x6 = pl~mcpToolCall('rules.history', jargs('group', 'src'), hdr(annAt))
c9 = body(pl~mcpToolCall('rules.coverage', jargs('endpoint', 'SourceControlLocation'), hdr(tomAt))); i9 = pl~mcpToolCall('rules.impact', jargs('endpoint', 'SourceControlLocation', 'from', 'prod', 'to', 'branch:try'), hdr(tomAt)); g9 = pl~mcpToolCall('rules.compare', jargs('group', 'src', 'from', 'try'), hdr(tomAt)); e9 = pl~mcpToolCall('rules.endpoints', jargs('endpoint', 'SourceControlLocation'), hdr(tomAt))
ok = errCode(x1) == 'NOT_FOUND' & x2['groups']~items = 0 & x3['endpoints']~items = 0 & x4['tasks']~items = 0 & errCode(x5) == 'NOT_FOUND' & errCode(x6) == 'NOT_FOUND' & c9['calls']['calls']~string >= 1 & \isError(i9) & \isError(g9) & \isError(e9)
call report 'DP27', ok & reg~guardRefusals = 0, errCode(x1) flat(x2) flat(x3) flat(x4) flat(c9) flatv(i9) flatv(g9) 'refusals' reg~guardRefusals

/* ---- the gateway over MCP: shown, never carried; no address to a read-only account ---- */
gd = '{"endpoint":"gate","parameters":[{"name":"repo","type":"STRING","required":true}],"groups":["src"],"returns":[{"name":"code","type":"STRING","values":["git","sourceforge"]}],"lookups":{"project":{"from":{"kind":"NOTED"},"gives":{"state":{"answer":"CHOICE","values":["running","ready"],"ifNoAnswer":"running"},"blockers":{"answer":"YESNO","ifNoAnswer":true}}}},"gateway":{"read":{"repo":"path.1"},"do":{"*":{"action":"PASS","target":"git"}},"targets":{"git":{"url":"https://git.example.org/api","rest":true,"credential":"git-key"}}}}'
z1 = pl~mcpToolCall('rules.endpoint_put', jargs('definition', gd), hdr(tomAt)); z2 = pl~mcpToolCall('rules.release', jargs('endpoint', 'gate'), hdr(tomAt)); z3 = pl~mcpToolCall('rules.gateway_try', jargs('endpoint', 'gate', 'stage', 'dev', 'path', '/alchemy/tree'), hdr(tomAt)); z4 = pl~mcpToolCall('rules.gateway_try', jargs('endpoint', 'gate', 'stage', 'dev'), hdr(tomAt)); z5 = pl~mcpToolCall('rules.endpoint_get', jargs('endpoint', 'gate'), hdr(tomAt)); z6 = pl~mcpToolCall('rules.endpoint_get', jargs('endpoint', 'gate'), hdr(ritaAt))
call report 'GW17', flatv(z3)~pos('"/api/alchemy/tree"') > 0 & flatv(z3)~pos('example.org') = 0 & flatv(z3)~pos('git-key') = 0 & flatv(z4)~pos('CLARIFY') > 0 & flatv(z5)~pos('git.example.org') > 0 & errCode(z6) \== '' & reg~guardRefusals = 0, flatv(z1) flatv(z2)~left(300) flatv(z3) flatv(z4) errCode(z6)

/* ---- MT01, MT02 in the core's journal: a decision, a call with a bad parameter, a try ---- */
m0 = metered(); x = pl~mcpToolCall('rules.call', jargs('endpoint', 'gate', 'stage', 'dev', 'parameters', '{"repo":"a"}'), hdr(tomAt)); m1 = metered(); x = pl~mcpToolCall('rules.call', jargs('endpoint', 'gate', 'stage', 'dev', 'parameters', '{"repo":7}'), hdr(tomAt)); m2 = metered(); x = pl~mcpToolCall('rules.gateway_try', jargs('endpoint', 'gate', 'stage', 'dev', 'path', '/a'), hdr(tomAt)); m3 = metered()
parse value m0 m1 m2 m3 with d0 v0 d1 v1 d2 v2 d3 v3
/* a trial of the gateway decides nothing: since 29 December 2026 nothing is reported for it ("No charge for no decision", Tom Dyer) */
call report 'MT02', d1 = d0 + 1 & v1 > v0 & d2 = d1 & v2 = v1 & d3 = d2 & v3 = v2, m0 '|' m1 '|' m2 '|' m3

/* ---- CO05: the tools of dev5 with the core's roles and guard ---- */
pe = '{"endpoint":"loan","parameters":[{"name":"income","type":"NUMBER","min":0,"required":true}],"groups":["loan"],"returns":[{"name":"ok","type":"STRING","values":["yes","no"]}],"data":{"about":"PEOPLE","effect":"SIGNIFICANT","decides":"MACHINE","law":["UK"],"basis":"CONTRACT","contact":"rights@bank.example.org"}}'
r5 = pl~mcpToolCall('rules.rule_put', jargs('group', 'loan', 'rule', '{"id":"low","title":"Too low","rule":"if income < 1000 then ok -> no"}'), hdr(tomAt)); r5 = pl~mcpToolCall('rules.endpoint_put', jargs('definition', pe), hdr(tomAt)); why = ''
h5 = pl~mcpToolCall('rules.holes', jargs('endpoint', 'loan'), hdr(tomAt)); b5 = body(h5); id5 = b5['hole']['id']; f5 = pl~mcpToolCall('rules.hole_fill', jargs('endpoint', 'loan', 'hole', id5, 'choice', '1', 'reason', 'Ann', 'agent', 'claude'), hdr(tomAt)); f6 = pl~mcpToolCall('rules.hole_fill', jargs('endpoint', 'loan', 'hole', id5, 'choice', '1'), hdr(ritaAt))
if b5['says']~pos('income is 1000 or more') = 0 | isError(f5) | \isError(f6) then why = why 'HOLES' flatv(h5)~left(600) flatv(f5)~left(300) errCode(f6)
r5 = pl~mcpToolCall('rules.release', jargs('endpoint', 'loan'), hdr(tomAt)); c5 = pl~mcpToolCall('rules.call', jargs('endpoint', 'loan', 'stage', 'dev', 'parameters', '{"income":500}'), hdr(tomAt)); rc5 = body(c5)['receipt']; rt = .json~new~toJson(rc5)
k5 = pl~mcpToolCall('rules.receipt_check', jargs('receipt', rt), hdr(tomAt)); o5 = pl~mcpToolCall('rules.review_open', jargs('receipt', rt), hdr(tomAt)); x5 = pl~mcpToolCall('rules.review_close', jargs('review', '1', 'outcome', 'UPHELD', 'reason', 'I looked at the payslips', 'agent', 'claude'), hdr(tomAt)); y5 = pl~mcpToolCall('rules.review_close', jargs('review', '1', 'outcome', 'CHANGED', 'reason', 'New payslips were sent'), hdr(tomAt)); l5 = pl~mcpToolCall('rules.reviews', jargs(), hdr(tomAt))
if isError(k5) | isError(o5) | \isError(x5) | isError(y5) | isError(l5) then why = why 'RECEIPT' flatv(k5)~left(300) flatv(o5)~left(300) errCode(x5) flatv(y5)~left(300)
if \isError(k5) then if \body(k5)['same']~value then why = why 'NOT SAME'
pd = '{"process":"lend","parameters":[{"name":"income","type":"NUMBER","required":true}],"steps":[{"id":"ok","ask":"loan","with":{"income":"input.income"},"go":["yes"]},{"id":"look","person":"Is this right?","go":["yes"]},{"id":"pay","do":"bank","with":{"income":"input.income"}}],"targets":{"bank":{"url":"https://bank.example.org/pay"}}}'
p5 = pl~mcpToolCall('rules.process_put', jargs('definition', pd), hdr(tomAt)); q5 = pl~mcpToolCall('rules.process_run', jargs('process', 'lend', 'stage', 'dev', 'parameters', '{"income":5000}'), hdr(tomAt)); st5 = .json~new~toJson(body(q5)['state']); s5 = pl~mcpToolCall('rules.process_continue', jargs('state', st5, 'answer', 'yes', 'agent', 'claude'), hdr(tomAt)); t5 = pl~mcpToolCall('rules.process_continue', jargs('state', st5, 'answer', 'yes'), hdr(tomAt)); u5 = pl~mcpToolCall('rules.process_run', jargs('process', 'lend', 'stage', 'dev', 'parameters', '{"income":5000}'), hdr(ritaAt)); w5 = pl~mcpToolCall('rules.processes', jargs(), hdr(tomAt))
if isError(p5) | isError(q5) | \isError(s5) | isError(t5) | \isError(u5) | isError(w5) then why = why 'PROCESS' flatv(p5)~left(300) flatv(q5)~left(300) errCode(s5) flatv(t5)~left(300) errCode(u5)
if \isError(t5) then if body(t5)['status'] \== 'NOT_DONE' then why = why 'CARRIED?' flatv(t5)~left(300)
m5 = pl~mcpToolCall('rules.snippet', jargs('endpoint', 'loan', 'language', 'python', 'stage', 'dev'), hdr(tomAt)); n5 = pl~mcpToolCall('rules.data', jargs('endpoint', 'loan', 'stage', 'dev'), hdr(tomAt)); if isError(m5) | isError(n5) then why = why 'READ' flatv(m5)~left(300) flatv(n5)~left(300)
do t over .array~of(.array~of('rules.process_put', jargs('definition', pd)), .array~of('rules.process_promote', jargs('process', 'lend', 'to', 'live')), .array~of('rules.review_open', jargs('receipt', rt)), .array~of('rules.review_close', jargs('review', '1', 'outcome', 'UPHELD', 'reason', 'I looked at the payslips')), .array~of('rules.review_delay', jargs('review', '1', 'months', '1', 'reason', 'x')), .array~of('rules.process_continue', jargs('state', st5, 'answer', 'yes'))); z = pl~mcpToolCall(t[1], t[2], hdr(ritaAt)); if \isError(z) then why = why 'RITA' t[1]; end
call report 'CO05', why == '' & reg~guardRefusals = 0, why 'refusals' reg~guardRefusals

/* ---- DP28: 60 rules on 10 parameters ---- */
slow = ''; worst = 0; ps = ''; do i = 0 to 9; if i < 6 then p = '{"name":"n'i'","type":"NUMBER","min":0,"max":1000}'; else if i < 8 then p = '{"name":"n'i'","type":"STRING","values":["A","B","C"]}'; else p = '{"name":"n'i'","type":"BOOLEAN"}'; ps = ps || ',' || p; end
do i = 1 to 60
  a1 = 'n' || (i // 6); if i // 2 = 1 then c8 = a1 '>' (500 + i * 7) 'and n' || (8 + i // 4 % 2) '= true then permitted -> no'; else c8 = a1 '<' (i * 4) 'and n' || (6 + i // 4 % 2) '= "A" then permitted -> refer'
  call timed 'rules.rule_put', jargs('group', 'big', 'rule', '{"id":"r'i'","rule":"if' c8~changeStr('"', '\"') || '"}')
end
call timed 'rules.endpoint_put', jargs('definition', '{"endpoint":"big","parameters":[' || ps~substr(2) || '],"groups":["big"]}')
r1 = timed('rules.release', jargs('endpoint', 'big')); cv = timed('rules.coverage', jargs('endpoint', 'big', 'of', 'dev')); call timed 'rules.rule_put', jargs('group', 'big', 'rule', '{"id":"r1","rule":"if n1 > 900 then permitted -> no"}'); call timed 'rules.impact', jargs('endpoint', 'big', 'from', 'dev', 'to', 'branch:main')
c7 = timed('rules.call', jargs('endpoint', 'big', 'stage', 'dev', 'parameters', '{"n0":3,"n1":4,"n2":5,"n3":600,"n4":7,"n5":8,"n6":"B","n7":"C","n8":true,"n9":false}')); call timed 'rules.call', jargs('endpoint', 'big', 'stage', 'dev', 'parameters', '{"n0":3,"n1":400}')
h8 = timed('rules.holes', jargs('endpoint', 'big')); if body(h8)~hasIndex('hole') then do; o8 = body(h8)['hole']; f8 = timed('rules.hole_fill', jargs('endpoint', 'big', 'hole', o8['id'], 'choice', o8['choices'][1]['choice'])); if isError(f8) then say 'FILL' flatv(f8)~left(300); end
/* KC09: the same rules with 50 kept cases. KC13: a read-only account */
do i = 1 to 50; r = pl~mcpToolCall('rules.case_put', jargs('endpoint', 'big', 'case', 'case' i, 'parameters', '{"n0":'i',"n1":'i * 9',"n2":500,"n3":'500 + i',"n4":7,"n5":8,"n6":"B","n7":"C","n8":true,"n9":false}', 'result', '{"permitted":"yes"}'), hdr(tomAt)); if isError(r) then do; say 'CASE' flatv(r)~left(300); leave; end; end
e1 = timed('rules.examples', jargs('endpoint', 'big', 'most', '200')); say 'EX11 seconds' e_; e2 = timed('rules.examples', jargs('endpoint', 'big', 'language', 'python')); say 'EX11 seconds' e_; call report 'EX09', \isError(e1) & \isError(e2) & body(e1)['examples']~items >= 40 & body(e2)['code']~pos('def old(p)') > 0, flatv(e1)~left(300) flatv(e2)~left(300)
/* BK08: baskets in the core. 12 rules on seven numbers, a call with 1,000 rows, a chain of ten steps with 40 rows */
rs = .array~of('sum(b.p * b.n) >= 100 then ship -> free', 'sum(b.p * b.n) < 100 then ship -> paid', 'count(b where k = "wine") > 0 then check -> yes', 'count(b where k = "wine") = 0 then check -> no', 'sum(b.n) > 50 then van -> yes', 'sum(b.n) <= 50 then van -> no', 'sum(b.p * b.n where k = "wine") > 500 and x > 5 then duty -> high', 'sum(b.p * b.n where k = "wine") <= 500 then duty -> low', 'x <= 5 and sum(b.p * b.n where k = "wine") > 500 then duty -> mid', 'count(b) > 20 and x > 7 then note -> long', 'count(b) <= 20 then note -> short', 'count(b) > 20 and x <= 7 then note -> mid')
do i = 1 to rs~items; call timed 'rules.rule_put', jargs('group', 'basket', 'rule', '{"id":"r'i'","rule":"if' rs[i]~changeStr('"', '\"') || '"}'); end
o_ = ''; do n over .array~of('ship:free,paid', 'check:yes,no', 'van:yes,no', 'duty:high,low,mid', 'note:long,short,mid'); parse var n n ':' v; o_ = o_ || ',{"name":"' || n || '","type":"STRING","values":["' || v~changeStr(',', '","') || '"]}'; end
cb = '{"name":"b","type":"ROWS","columns":[{"name":"k","type":"STRING"},{"name":"p","type":"NUMBER","min":0},{"name":"n","type":"NUMBER","min":1,"whole":true}]}'
b1 = timed('rules.endpoint_put', jargs('definition', '{"endpoint":"basket","parameters":[' || cb || ',{"name":"x","type":"NUMBER","min":0,"max":9,"whole":true}],"groups":["basket"],"returns":[' || o_~substr(2) || ']}')); b2 = timed('rules.release', jargs('endpoint', 'basket')); call timed 'rules.coverage', jargs('endpoint', 'basket', 'of', 'dev')
b3 = timed('rules.examples', jargs('endpoint', 'basket')); say 'BK08 seconds examples' e_; row_ = '{"k":"wine","p":1.25,"n":2},'
b4 = timed('rules.call', jargs('endpoint', 'basket', 'stage', 'dev', 'parameters', '{"x":3,"b":[' || row_~copies(1000)~strip('T', ',') || ']}')); say 'BK08 seconds 1,000 rows' e_
t_ = ''; do i = 1 to 10; t_ = t_ || ',{"id":"s'i'","ask":"basket","with":{"b":"input.b","x":"input.x"},"by":"van","go":["yes"]}'; end
b5 = timed('rules.process_put', jargs('definition', '{"process":"long","parameters":[' || cb || ',{"name":"x","type":"NUMBER"}],"steps":[' || t_~substr(2) || ']}')); b6 = timed('rules.process_run', jargs('process', 'long', 'stage', 'dev', 'parameters', '{"x":3,"b":[' || row_~copies(40)~strip('T', ',') || ']}')); say 'BK08 seconds chain' e_
ok_ = .true; do z over .array~of(b1, b2, b3, b4, b5, b6); if isError(z) then ok_ = .false; end; why = flatv(b1)~left(200) flatv(b2)~left(200) flatv(b3)~left(200) flatv(b4)~left(200) flatv(b5)~left(300) flatv(b6)~left(300)
if ok_ then ok_ = body(b3)['examples']~items >= 10 & body(b4)['result']['duty'] == 'mid' & body(b6)['status'] == 'DONE'; call report 'BK08', ok_, why
kr = timed('rules.release', jargs('endpoint', 'big')); kp = timed('rules.cases', jargs('endpoint', 'big')); kl = pl~mcpToolCall('rules.promote', jargs('endpoint', 'big', 'to', 'live'), hdr(tomAt))
ro1 = pl~mcpToolCall('rules.case_put', jargs('endpoint', 'big', 'case', 'x', 'parameters', '{"n0":1}', 'result', '{"permitted":"yes"}'), hdr(ritaAt)); ro2 = pl~mcpToolCall('rules.case_remove', jargs('endpoint', 'big', 'case', 'x'), hdr(ritaAt))
call report 'KC13', body(kr)['cases']~string == '50' & body(kp)['count']~string == '50' & isError(kl) & isError(ro1) & isError(ro2) & flatv(ro1)~pos('NOT_FOUND') = 0, flatv(kl)~left(300) flatv(ro1)~left(200)
say 'SLOWEST' worst slow
np = pl~mcpToolCall('rules.promote', jargs('endpoint', 'big', 'to', 'live'), hdr(tomAt))
call report 'DP28', worst < 1 & \body(r1)['proved']~value & flatv(np)~pos('not proved') + flatv(np)~pos('gaps') > 0 & body(r1)['proof']['permitted']['proof'] == 'SAMPLED' & \isError(c7), worst slow flatv(r1)~left(300) flat(body(c7))
if reg~guardRefusals \= 0 then bad = bad 'guard refusals' reg~guardRefusals
call report 'BR25', bad == '', bad
say 'PLUGIN GUARD refusals' reg~guardRefusals
exit 0

timed:
  use arg tool_, args_
  call time 'R'; r_ = pl~mcpToolCall(tool_, args_, hdr(tomAt)); e_ = time('E')
  if e_ > 0.5 then slow = slow tool_ e_~format(,2); if e_ > worst then worst = e_
  if isError(r_) then slow = slow tool_ 'ERROR' flatv(r_)~left(300)
  return r_
many: procedure
  use arg q; d = .directory~new; do i = 2 to q~items by 2; d[q[i]] = .JsonString~new(q[i + 1]); end; return d
first: procedure
  use arg l
  out = .array~new; do t over l['tools']; if t['name']~left(6) == 'rules.' then if wordpos(t['name']~substr(7), 'check convert_dmn decide languages list publish select') > 0 then out~append(t['name']); end
  s = ''; do n over out~sort; s = s n; end
  return s
names: procedure
  use arg l
  out = .array~new
  do t over l['tools']; if t['name']~left(6) == 'rules.' then out~append(t['name']); end
  s = ''; do n over out~sort; s = s n; end
  return s
body: procedure
  use arg r
  if \r~hasIndex('structuredContent') then return r
  return .json~new~fromJson(.CmJson~canon(r['structuredContent']))
flat: procedure
  use arg r
  return .CmJson~canon(r)~left(500)
copyFile: procedure
  use arg f, destDir
  address system "cp '"f"' '"destDir"/'"
  return

stateOf: procedure
  use arg svc, id
  do row over svc~pluginList
    if row['id'] == id then return .array~of(row['state'], row['reason'])
  end
  return .array~of('UNKNOWN', '')

isError: procedure
  use arg r
  if \r~isA(.directory) then return .false
  if \r~hasIndex('isError') then return .false
  return r['isError']~value = 1

errCode: procedure
  use arg r
  if \isError(r) then return ''
  return r['structuredContent']['code']

note:
  use arg r
  if isError(r) then errors~append(r)
  return

flatv: procedure
  use arg r
  if \r~isA(.directory) then return r~string
  if \r~hasIndex('structuredContent') then return r~string
  return .CmJson~canon(r['structuredContent'])

jargs: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = .JsonString~new(arg(i + 1))
  end
  return d

token: procedure expose verifier
  use arg svc, s, client, ruri, res
  chal = .Pkce~challenge(verifier)
  base = jd('client_id', client, 'redirect_uri', ruri, 'response_type', 'code', 'code_challenge', chal, 'code_challenge_method', 'S256', 'resource', res, 'scope', 'cornerman', 'state', 'st')
  a = svc~oauth~authorize(base, s)
  ap = svc~oauth~approve(a~HEADERS['X-Cornerman-Tx'], s, .true)
  t = svc~oauth~token(jd('grant_type', 'authorization_code', 'code', qp(ap~LOCATION, 'code'), 'client_id', client, 'redirect_uri', ruri, 'code_verifier', verifier, 'resource', res))
  return t~BODY['access_token']

config:
  use arg name, roleLine, nodeName, zoneName, policyDir
  nodeDir = work || name
  c = .directory~new
  c~ROOT = nodeDir || sep || 'state'
  c~SECRETS = nodeDir || sep || 'secrets'
  c~LOGS = nodeDir || sep || 'logs'
  c~ROLEFILE = nodeDir || sep || 'role'
  c~SNAPSHOTS = nodeDir || sep || 'snapshots'
  c~PLUGINS = nodeDir || sep || 'plugins'
  c~POLICIES = policyDir
  c~NODE = nodeName
  c~ZONE = zoneName
  c~HOLDPKG = holdDir
  c~SERVICEPKG = here
  c~BRIDGE = bridge
  call mkdir nodeDir
  call writeLines c~ROLEFILE, .array~of(roleLine)
  .ShCornerman~provisionSecrets(c~SECRETS)
  address system "cp '"keys"/statement.key' '"keys"/transfer.key' '"keys"/oauth.key' '"c~SECRETS"/'"
  return c

signIn: procedure
  use arg s, mbox, address
  x = s~signin~request(address)
  text = mbox~sent[mbox~sent~items]~TEXT
  parse var text . '?t=' tok '0a'x .
  c = s~signin~confirm(tok~strip)
  return c~SESSION

jd: procedure
  d = .directory~new
  do i = 1 to arg() by 2
    d[arg(i)] = arg(i + 1)
  end
  return d

hdr: procedure
  use arg tok
  d = .directory~new
  d['Authorization'] = 'Bearer' tok
  return d

qp: procedure
  use arg loc, name
  parse var loc . '?' q
  do p over q~makeArray('&')
    parse var p k '=' v
    if k = name then return .AuthUriCodec~decodeComponent(v)
  end
  return ''

mkdir: procedure
  use arg d
  address system "mkdir -p '"d"'"
  return

writeLines: procedure
  use arg f, lines
  s = .stream~new(f)
  s~open('write replace')
  do l over lines
    s~lineOut(l)
  end
  s~close
  return

fileText: procedure
  use arg f
  s = .stream~new(f)
  s~open('read')
  t = s~charIn(1, s~chars)
  s~close
  return t

report: procedure
  use arg id, ok, detail = ''
  if ok then say id 'PASS'; else say id 'FAIL' detail
  return
::class RecordedFetcher
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-23"
::attribute calls
::method init
  expose docs
  docs = .directory~new
  self~calls = 0
::method put
  expose docs
  use strict arg url, status, body
  d = .directory~new
  d~STATUS = status
  d~BODY = body
  d~MAXAGE = 3600
  docs[url] = d
::method get
  expose docs
  use strict arg url
  self~calls = self~calls + 1
  if docs~hasIndex(url) then return docs[url]
  d = .directory~new
  d~STATUS = 404
  d~BODY = ''
  return d
/* the core's own METER lines: decisions, rules evaluated */
::routine metered
  call SysFileTree value_of_work() || '*_journal.log', 'jf.', 'FOS'; d = 0; v = 0
  do i = 1 to jf.0
    s = .stream~new(jf.i); do line over s~arrayIn; p = line~pos('METER rules rules.'); if p = 0 then iterate; parse value line~substr(p) with . . id n .; if id == 'rules.decisions' then d = d + n; if id == 'rules.evaluated' then v = v + n; end; s~close
  end
  return d v
::routine value_of_work
  return .environment~at('RULES.TEST.WORK')
::requires "CornermanService.cls"
::requires "CornermanRoutes.cls"
::requires "TestZones.cls"
::requires "json.cls"
