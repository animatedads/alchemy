/* test_sphere.rex: structural check of the slam-decision-index sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 20-21 December 2026 (v0.17); v0.18 Claude (Fable 5.2), 22 December 2026.
 * Shape taken from the slam-sleeperhold sphere's test (Claude (Opus 5.5)).
 * No runtime or network needed. Prints FAIL lines and one PASS or FAIL
 * summary; exit 0 only if all pass. JSON objects come back from json.cls as
 * directories: keys are read with [] (exact case). */
parse source . . me
root = filespec('location', me)'..'
sid = 'slam-decision-index'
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
call check integ['publish']['tree']['path'] = 'spheres/oorexx_slam_decision_index_gopher_sphere_v'sphere['version'], 'publish path carries the sphere version'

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
call check articles~items >= 34, 'at least 34 articles ('articles~items')'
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
call check corpus['records']~items >= 6, 'continuity corpus has 6 or more records'

/* the load-bearing words must be present somewhere in the packs */
all = ''
call SysFileTree pack'/*.json', 'every.', 'FOS'
do i = 1 to every.0
  s = .stream~new(every.i)
  all = all s~charin(1, s~chars)
  s~close
end
needles = .array~of('REQ-00014255', 'steel-cage-machines', 'c09f100c5dca926011a473aeffc382483e9906fe66bd733297e30989b60cc555', 'REQ-00016237', 'not modelled here', 'd9adb29ce914ebbf208c1aa9e9349eb91b16849cbf49aaf882bd9640a74239de', '0 9 13 * 5', 'two Jacksons', '66 of the 181', 'SLAMCLARIFY.ALL', 'date.clarify', 'Question, Clarify, Response, Answer', 'proper reasonable SI values', 'REQ-00013853', 'measure.clarify', 'Tom Dyer', 'Claude (Opus 5.5)', 'slam-decision-index', '/v1/systemone', -
  'HANG_ON', 'PHIA', 'Full score', '1,000 ms', '60.24', '74.78', '36.88', 'Home appliances', -
  'CRUXEval', 'CLadder', 'ChessBench', 'POP909', '2026091807', 'dispatch', 'oorexx_logging', -
  'ALCHEMYTEST', 'customer unhappy', 'problem urgent', '1500 documents', '7,500', 'fallback', -
  'as what it is', '9bf45950a2e27902dfcbd4cbb0516bca7051477b1a75d55a7bb69612d662bed0', -
  '25c6ec7b6b5f44a216c63c3a700de3a9c6d6699d', 'Nemotron', '18.3 ms', '88/88', 'oorexx_slam_decision', 'UNGUARDED', 'one MI per core', '33695d5e96b12dfade2d36bf27a7e4cc8801acf7a688f0f283b14cb10d0c32de', 'LLM-style API', '56.53', '5dfadb775ac02929c89f323e8a72d877f9314a0f0313a80b292166c6c4fcfcdb', 'AMBIGUOUS', 'NO_REFERENT', 'coverage-adjusted', 'Nemotron-3.5-Decision-8B', 'slam-decision-electronics', 'fromSpec', 'computed apart', 'frozen', 'TLS', '6f3d237a9a9918a4c3bd0c5ed6c8469ca86a7c81211f9a487e93888e94f413ab', '0.9895', 'REQ-00013619', 'findCommand', 'SLAM_PKGDB', 'REQ-00013623', '413ee1bc68d910f7cd7a19c2354538cb83a60d09c63c3708a0c7027144f02b1c', 'slam-decision-suse', 'slam-decision-route', 'CapabilityGate', 'can''t tell means sovereign', 'GATED', 'a820602e829fac8aa510446d151b2332928e538a5e189492e1d8f54f008af43f', 'Gemini', 'CmProviderRouter', 'RouteWorkSpec', 'work_spec', 'claude-opus-5-5', 'repair.fix', 'LANGUAGE_UNCLEAR', '1de17243bbb43be55f18cba9b15c5b364d143d4d67cbb6d70a37e1541a5f0ef1', 'slam-decision-repair', 'XmlNativeParser', '62d52ce792d5594bcc94f25fff1a84e50cdb68957546e7b561dc3328b8389931', 'gpt-6.3-astra', 'gemini-4-argon', 'grok-4.7', '6372f1e10e976cd53fa74d0b6cd3edc0e718a9e167f2bf0cae52682117e474e7', '9f8822b4ab9b871a3c403928a18466e5f4b1b256b089bf7c1fe0453ac93abfe8', '16656589958e2f502a4ccecd311abd67b175f32851e3a9184f04db123708e07d', 'tumbleweed.pkgdb', 'held-out', 'cmp -s', 'b74587c8142eeb4e735585bfab55d271456040f3b49e925425d038b0f420981c', 'zsh 5.9', 'bash 3.2.57', 'brew.pkgdb', '58a8266d0a3e31b073b6a85e37b7c9dd151115ba9174276f5a491f205cd85de8', 'Fable 5.2', '627c944544cfb43abf9a32789ab62e67431a15c8a2f1d57dc6d1656dbf851afe', 'PowerShell 7.4.6', 'ps51', '0219d7265ecb0ed3d7796e59d04cf681839515d28985ed37fa23c64bb5fe663e', 'BLANK_IN_OPERAND', '911bc002a37003f29d987c0c56af88548481715f43743d57abe61ee81a9b000e', '491 of 500', 'ff5f7d86399433944b741d2fc85a0b74d6742481b01e4a5b797369e0abd81d3b', 'CONTEXT_SILENT', 'JAVA_NOT_CHECKED', '94912c22d418bbc2851afdd712ae584299aa5349e7dc81c1c365f23bc527ee55')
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
