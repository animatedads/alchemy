/* test_sphere.rex: structural check of the slam-sleeperhold sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026; v0.3 needles 5 December 2026; v0.4 needles 21 December 2026.
 * Shape taken from the slam-bostoncrab sphere's test (Claude (Opus 5.5)).
 * No runtime or network needed. Prints FAIL lines and one PASS or FAIL
 * summary; exit 0 only if all pass. JSON objects come back from json.cls as
 * directories: keys are read with [] (exact case). */
parse source . . me
root = filespec('location', me)'..'
sid = 'slam-sleeperhold'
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
call check integ['publish']['tree']['path'] = 'spheres/oorexx_slam_sleeperhold_gopher_sphere_v'sphere['version'], 'publish path carries the sphere version'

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
call check articles~items >= 9, 'at least 9 articles ('articles~items')'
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
needles = .array~of('Tom Dyer', 'Claude (Opus 5.5)', 'REGRESSION', 'RELABEL', 'REPROMOTION', 'ARITHMETIC', -
  'CYCLE', 'ESCALATE', 'SETTLED_WITH_GAPS', 'fork.txt', 'ledger.txt', 'templates.src', 'sources.src', -
  'concepts.src', 'PHIA', 'oorexx_logging', 'sleeper-hold', 'tightening test 2', 'R-A', 'R-B', 'R-C', -
  '29.63%', 'anti-capitulation', 'RESULT', 'publish.tree', '20261205T115553Z-866d0e469978-4e6ee0a0', 'TENANT', 'SHA-256', 'P1', 'prices.src', 'facts.src', 'CacheProbe', -
  'DUPLICATE', 'CONTRADICTS-DECISION', 'RELOAD', 'REQ-00008199', 'SEAL.sha256', '20261205T181946Z-09315a48b0f5-813e56a3', -
  'hold.check', 'hold.reframe', 'slot.store', 'slot.search', 'slot.recall', 'actorId', 'WireUIResult', 'Admiralty', 'WIDENED', 'REQ-00012383', 'Adrian Sutherland', '20261221T151453Z-ac18f5c1b9a7-16147ffa', 'quantifier', 'REQ-00013657')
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
