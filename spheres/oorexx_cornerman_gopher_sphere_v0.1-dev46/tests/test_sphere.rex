/* test_sphere.rex: structural check of the cornerman sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026 (Sleeper Hold sphere); Cornerman needles 5 December 2026; dev2: phase-1 availability terms replace the superseded dev1 design terms; dev3: corporate policy and sovereign-zone terms; dev4: Sovereign Fronted terms; dev5: C8 OAuth terms; dev6: front-door terms; dev7: files and storage terms; dev8: admin console and zonal terms; dev9: zonal front door terms; dev10: service routing terms; dev11: operator book tool terms; dev12: per-node script terms; dev13: sovereign public name terms; dev14: mail terms; dev15: key check terms; dev16: no-shell terms; dev17: estate terms.; dev18 needles Claude (Fable 5.2), 10 Dec 2026; dev19 needles Claude (Opus 5.5), 11 Dec 2026; dev20 needles Claude (Opus 5.5), 12 Dec 2026; dev21 needles Claude (Opus 5.5), 13 Dec 2026; dev22 needles Claude (Opus 5.5), 13 Dec 2026; dev23 needles Claude (Opus 5.5), 21 Dec 2026; dev24 needles Claude (Fable 5.2), 21 Dec 2026; dev25 needles Claude (Opus 5.6), 21 Dec 2026; dev26 needles Claude (Fable 5.2), 22 Dec 2026; dev27 needles Claude (Fable 5.2), 22 Dec 2026; dev28 needles Claude (Fable 5.2), 22 Dec 2026; dev29 needles Claude (Fable 5.2), 23 Dec 2026; dev30 needles Claude (Opus 5.6), 23 Dec 2026; dev31 needles Claude (Opus 5.6), 23 Dec 2026; dev32 needles Claude (Opus 5.6), 23 Dec 2026; dev33 needles Claude (Opus 5.6), 23 Dec 2026; dev34 needles Claude (Opus 5.6), 24 Dec 2026; dev35 needles Claude (Opus 5.6), 24 Dec 2026; dev36 needles Claude (Opus 5.6), 24 Dec 2026; dev37 needles Claude (Opus 5.6), 24 Dec 2026; dev38 needles Claude (Opus 5.6), 24 Dec 2026; dev39 needles Claude (Opus 5.6), 24 Dec 2026; dev40 needles Claude (Opus 5.6), 25 Dec 2026; dev41 needles Claude (Opus 5.6), 25 Dec 2026; dev42 needles Claude (Opus 5.6), 26 Dec 2026; dev43 needles Claude (Opus 5.6), 27 Dec 2026
 * Shape taken from the slam-bostoncrab sphere's test (Claude (Opus 5.5)).
 * No runtime or network needed. Prints FAIL lines and one PASS or FAIL
 * summary; exit 0 only if all pass. JSON objects come back from json.cls as
 * directories: keys are read with [] (exact case). */
parse source . . me
root = filespec('location', me)'..'
sid = 'cornerman'
pack = root'/packs/'sid
fails = 0

sphere   = readJson(pack'/00-sphere.json')
policy   = readJson(pack'/01-access-policy.json')
profile  = readJson(root'/profiles/'sid'.json')
manifest = readJson(root'/SOURCE_MANIFEST.json')
corpus   = readJson(pack'/corpora/'sid'.continuity.json')
integ    = readJson(root'/integration.json')

call check sphere['id'] = sid, 'sphere id'
call check sphere['kind'] = 'sphere', 'sphere kind'
call check policy['id'] = sphere['access_policy'], 'access policy matches the sphere'
writes = 0
do rule over policy['rules']
  if rule['actions']~hasItem('write') then writes = writes + 1
end
call check writes = 0, 'access policy grants no write'
call check profile['id'] = sid, 'profile id'
call check profile['packs']~hasItem('packs/'sid), 'profile names packs/'sid
call check integ['package']['kind'] = 'sphere', 'integration kind is sphere'
call check integ['publish']['tree']['path'] = 'spheres/oorexx_cornerman_gopher_sphere_v'sphere['version'], 'publish path carries the sphere version'

sections = .set~new
do sec over sphere['sections']
  sections~put(sec['id'])
end
pins = .set~new
do key over manifest['sources']~allIndexes
  src = manifest['sources'][key]
  pins~put(src['artifact'] src['sha256'])
end

call SysFileTree pack'/articles/*.json', 'files.', 'FO'
articles = .directory~new
do i = 1 to files.0
  aname = filespec('name', files.i)
  aname = left(aname, length(aname) - 5)
  articles[aname] = readJson(files.i)
end
call check articles~items >= 7, 'at least 7 articles ('articles~items')'
do aname over articles~allIndexes
  art = articles[aname]
  call check art['id'] = aname, aname': id is the file name'
  call check art['sphere'] = sid, aname': sphere'
  call check art['kind'] = 'article', aname': kind'
  call check sections~hasIndex(art['section']), aname': section exists'
  call check art['summary']~length > 200, aname': summary says something'
  call check art['invariants']~items > 0, aname': has invariants'
  call check art['provenance']~items > 0, aname': has provenance'
  do prov over art['provenance']
    sha = prov['sha256']
    call check length(sha) = 64, aname': sha256 is 64 characters'
    call check verify(sha, '0123456789abcdef') = 0, aname': sha256 is lower-case hex'
    call check pins~hasIndex(prov['artifact'] sha), aname': provenance pinned in SOURCE_MANIFEST' prov['artifact']
  end
  do rel over art['related']
    call check articles~hasIndex(rel), aname': related' rel 'exists'
  end
end
do entry over sphere['start_here']
  call check articles~hasIndex(entry), 'start_here' entry 'exists'
end
call check corpus['kind'] = 'corpus', 'corpus kind'
call check corpus['sphere'] = sid, 'corpus sphere'
call check corpus['records']~items >= 7, 'continuity corpus has 7 or more records'

/* the load-bearing words must be present somewhere in the packs */
all = ''
call SysFileTree pack'/*.json', 'every.', 'FOS'
do i = 1 to every.0
  s = .stream~new(every.i)
  all = all s~charin(1, s~chars)
  s~close
end
extra431 = .array~of('cornerman.taskdriver', 'CRTBNDRPG', 'aix32', 'REQ-00016017')
extra43 = .array~of('cornerman.pluginpage', 'hostStopping', 'MCP Apps', 'REQ-00015803')
extra42 = .array~of('cornerman.usetool', 'cornerman.task', 'requires.tools', 'UB_UNINITIALIZED', 'REQ-00015541')
extra41 = .array~of('cornerman.linked', 'claudebilling=ON', 'PAYER_CHANGED', 'vault_link', 'REQ-00015451')
extra40 = .array~of('cornerman.approvals', 'approval_answer', 'NEEDS_APPROVAL', 'REQ-00015417')
extra39 = .array~of('cornerman.claudesignin', 'idp_hint=claude', 'claude-client.secret', 'REQ-00015331', 'RS256')
extra38 = .array~of('cornerman.ownmi', 'cornerman_plugin_host.rex', 'pluginlinks', 'REQ-00015003', 'x-cornerman-content')
extra37 = .array~of('cornerman.connections', 'usage.status', 'waitidle', 'REQ-00014849', 'SERVER_PARTS')
extra36 = .array~of('cornerman.questions', 'context~ask', 'QUESTION.SENT', 'REQ-00014779', 'asktimeout')
extra35 = .array~of('cornerman.outsideallowance', 'OUTSIDE', 'REQ-00014645', 'REQ-00014637')
extra34 = .array~of('cornerman.programs', 'PROGRAM', 'Idempotency-Key', 'REQ-00014301', '/api/WORD/')
extra33 = .array~of('cornerman.allowance', 'wlu.book', 'ALLOWANCE_USED', 'REQ-00014269', 'appendLine')
extra32 = .array~of('cornerman.vendorrules', 'CUT_SHORT', 'OUTLIMIT', 'REQ-00014221', 'claude-opus-5-6')
extra31 = .array~of('cornerman.userpages', '/keys', '/opinions', 'REQ-00014199', 'KEYS.STORE', 'confirmAt')
extra30 = .array~of('cornerman.outside', 'outside=LIVE', 'cornerman.rex outsidecheck', 'REQ-00014147', 'UNCERTAIN', 'OUTSIDE_OFF')
extra29 = .array~of('cornerman.clientmeta', 'client_id_metadata_document_supported', 'REQ-00014111', 'optional', 'RECIPIENT:UNDECLARED')
extra28 = .array~of('cornerman.mailsubmit', 'mail=SUBMIT', 'cornerman.rex mailcheck', 'mail=OUTBOX', 'REQ-00014047', 'REQ-00014071', 'MAIL_STALE')
extra27 = .array~of('cornerman.mi', 'cornerman.rex selftest', 'MANIFEST.txt', 'listener.stop', 'REQ-00013929', 'REQ-00013941', 'rexxos-node-deploy')
extra26 = .array~of('cornerman.jsontext', 'CmJson~parse', 'surrogate', 'REQ-00013829', 'REQ-00013833', 'no longer pads')
extra25 = .array~of('CmHttpDoor', 'CmServiceQueue', 'SockGetHostByName', 'cornerman.rex unlisten', 'CmPluginSurface~ok', 'REQ-00013745', 'Fable 5.2')
extra24 = .array~of('CmMcpAdapter', 'server/discover', '-32020', '-32022', 'subscriptions/listen', 'book draft plugins', 'REQ-00013727')
extra23 = .array~of('plugins.book', 'CmPluginGuard', 'PLUGIN.<ID>.<VERB>', 'NEEDS_WEB', 'REQ-00013667', 'policyDigest')
needles = .array~of('Tom Dyer', 'Claude (Opus 5.5)', 'Cornerman', 'BYOK', 'GATE_NOT_MET', 'NOT_CONFIRMED', 'EXPIRED', 'STALE', 'ALREADY_SENT', -
  'ChaCha20', 'HMAC-SHA-512', 'P1', 'REQ-00008207', '20261205T184612Z-d39547738fe5-1747e769', 'newyork1', 'cornerman.rasenfalcon.com', -
  'oorexx_slam_sleeperhold_v0.3', 'opinion.prepare', 'opinion.send', 'opinion.status', 'confirm', 'PHIA', -
  'one-time link', 'SameSite=Lax', 'BUSY_SNAPSHOT', 'FENCED', 'STANDBY', 'VACUUM INTO', 'cornerman.snap', 'cornerman_flip.rex', 'RPO', 'epoch', 'REQ-00008221', '20261205T194022Z-6a2a63ce7c1d-6976bea5', -
  'REQ-00008237', '20261205T203936Z-90855e2274c7-82a9417c', 'SOVEREIGN_DATA', 'POLICY_OVERRIDE', 'REFER', 'UKEU', 'cornerman-sovereign', 'CANNOT TELL', 'TESTIMONY', 'Sovereign Fronted', -
  'REQ-00008243', '20261205T210055Z-b5bd79026442-ec98bb54', 'fronted.open', 'fronted.return', 'UNKNOWN_HANDLE', 'LEAK', 'FRONTED_RETAIN_MAX_DAYS', 'pseudonymisation', -
  'REQ-00008283', '20261206T203351Z-a75eb6051df7-101d29d7', 'oauth-protected-resource', 'client_id_metadata_document_supported', 'PKCE', 'oauth.key', -
  'REQ-00008323', '20261207T170226Z-0d5de11883aa-61ab1ce3', 'SessionDispatcher', 'CORNERMAN.MCP', 'CORNERMAN.USER.READONLY', 'CAPABILITY_REQUIRED', 'AUTHORITY_UNAVAILABLE', 'attribution.key', -
  '20261207T172525Z-37689eb14501-027f8fe9', 'FRONTED.UPLOADTICKET', 'FRONTED.DOWNLOADTICKET', 'UNSUPPORTED_FORMAT', 'QUOTA', 'ShFileBox', 'AD01-AD15', 'TOTP', -
  '20261207T201527Z-94fc0726f157-705cd5d2', 'CORNERMAN.ADMIN', 'ZONE_DENIED', 'SECOND_FACTOR_REQUIRED', 'zone.book', 'RECIPIENTS', 'REQ-00008427', -
  'CORNERMAN.DOORS', 'RECIPIENT:UNDECLARED', 'CmDoorHost', 'REQ-00008609', 'REQ-00008459', 'DZ16', 'JsonString', -
  'cornerman.services', 'SERVICE_BOOK_UNAVAILABLE', 'REQ-00008685', 'SV16', 'services.book', 'NO_ELIGIBLE_ROUTE', 'UNKNOWN_BILLING', '20261208T114738Z-1b5383c7135e-7d2342b6', -
  'cornerman.books', 'REQ-00008733', 'BK16', 'THIS_EXPIRED', 'SERVICES_WOULD_BREAK', 'KEY_MODE', 'DRAFT_CHARACTER', 'cornerman-books.log', 'module_version', '20261208T130945Z-dd5a0c2fd6e8-8964e79f', -
  'cornerman_books_node.rex', 'REQ-00008757', 'NB17', 'newyork1.facts', 'sparse-checkout', 'admin_countries', '20261208T174225Z-cf70d961a1b3-54fed684', -
  'cornerman.sovereign', 'REQ-00008769', 'SN05', 'london1.facts', 'cornerman-sovereign.rasenfalcon.com', 'baseUrl', '20261208T183418Z-994c64f9c934-e5a9c5ba', -
  'cornerman.mail', 'REQ-00008883', 'ML11', 'cornerman@rasenfalcon.com', 'CMS_STREAM', 'MAIL_ESTATE_UNWIRED', 'DKIM_CRLF_REQUIRED', '20261209T001538Z-2ae5ee93df2c-7b2b9b61', -
  'cornerman.keys', 'REQ-00008899', 'KY16', 'cornerman_keys_node.rex', 'emailProtection', 'MAIL_CERT_PURPOSE', 'DKIM_KEY_REUSED', '20261209T122615Z-31d70bb1157e-240b9671', -
  'cornerman.noshell', 'REQ-00009009', 'NS09', 'CMARCHIVE', 'SNAPSHOT_FORMAT', 'oorexx_posix', 'Queue Fabric', '20261209T145032Z-155d4a5f5ad9-02b5c9b3', -
  'cornerman.estate', 'REQ-00009193', 'ES09', 'oorexx_archive', 'lastEvidence', 'Body Slam', 'extractFresh', 'cornerman.submit', 'REQ-00009793', 'RS14', 'MAIL_CARRIER_UNWIRED', 'MAIL_RECEIPT_MISMATCH', '20261210T202223Z-4b8f67f3bfbf-2295c530', -
  'cornerman.fresh', 'REQ-00010467', 'FR10', 'FROM_MODEL_KNOWLEDGE', 'As of (Cornerman', 'turn.stamp', 'fresh.recheck', 'REQ-00010469', '20261211T230435Z-f975820143e6-c7259193', -
  'cornerman.dated', 'REQ-00010541', 'OF10', 'packetNotes', '7. DATES', 'WITHDRAWN', '20261212T101541Z-1ebf478703d0-d9b0372e', -
  'cornerman.nelson', 'REQ-00011123', 'NL10', 'oorexx_slam_fullnelson_v0.1-dev9', 'FN17', 'known failing gate', '20261213T092533Z-017e2ca3dd7b-1da7ca99', -
  'cornerman.async', 'REQ-00011261', 'AS12', 'ShRequestIds', 'NOT_DISPATCHED', 'HMAC-SHA512', '20261213T121305Z-36ce7c0e5e21-6986369e')
extra45 = .array~of('cornerman.optionaltools', 'tools_optional', 'hasTool', 'NOT_THERE', 'PT14', 'Claude (Fable 5.2)', '20261231T010540Z-062134afcd68-7edd44fd')      /* dev45, Claude (Fable 5.2) */
do needle over extra45
  needles~append(needle)
end
extra46 = .array~of('cornerman.faults', 'CmFault', 'FL09', 'allowed.txt', 'REQ-00016417', 'Claude (Sonnet 5.6)', '20261229T010347Z-a2f07c24fe2a-1b2defe1')      /* sphere dev46, Claude (Sonnet 5.6) */
do needle over extra46
  needles~append(needle)
end
do needle over extra431
  needles~append(needle)
end
do needle over extra43
  needles~append(needle)
end
do needle over extra42
  needles~append(needle)
end
do needle over extra41
  needles~append(needle)
end
do needle over extra40
  needles~append(needle)
end
do needle over extra39
  needles~append(needle)
end
do needle over extra38
  needles~append(needle)
end
do needle over extra37
  needles~append(needle)
end
do needle over extra36
  needles~append(needle)
end
do needle over extra35
  needles~append(needle)
end
do needle over extra34
  needles~append(needle)
end
do needle over extra33
  needles~append(needle)
end
do needle over extra32
  needles~append(needle)
end
do needle over extra31
  needles~append(needle)
end
do needle over extra30
  needles~append(needle)
end
do needle over extra29
  needles~append(needle)
end
do needle over extra28
  needles~append(needle)
end
do needle over extra27
  needles~append(needle)
end
do needle over extra26
  needles~append(needle)
end
do needle over extra25
  needles~append(needle)
end
do needle over extra24
  needles~append(needle)
end
do needle over extra23
  needles~append(needle)
end
do needle over needles
  call check all~pos(needle) > 0, 'packs mention' needle
end

if fails = 0 then say 'PASS' sid 'sphere:' articles~items 'articles,' corpus['records']~items 'continuity records,' manifest['sources']~items 'pinned sources'
else say 'FAIL' sid 'sphere:' fails 'check(s) failed'
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say 'FAIL' label
  end
  return

readJson: procedure
  use arg path
  return .json~fromJsonFile(path)

::requires 'json.cls'
