/* test_sphere.rex: structural check of the steel-cage-machines sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 28 December 2026.
 * Shape taken from the slam-decision-index sphere's test (Claude (Opus 5.5)).
 * No runtime or network needed. Prints FAIL lines and one PASS or FAIL
 * summary; exit 0 only if all pass. JSON objects come back from json.cls as
 * directories: keys are read with [] (exact case). */
parse source . . me
root = filespec('location', me)'..'
sid = 'steel-cage-machines'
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
call check integ['publish']['tree']['path'] = 'spheres/oorexx_steel_cage_machines_gopher_sphere_v'sphere['version'], 'publish path carries the sphere version'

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
call check articles~items >= 8, 'at least 8 articles ('articles~items')'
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
needles = .array~of('Tom Dyer', 'Claude (Fable 5.2)', 'steel-cage-machines', 'REQ-00016343', 'REQ-00016345', 'REQ-00016347', 'not modelled here', 'setShellSessionClass', 'addModule', 'world~net', '2,112', 'Connection refused', 'TcpEndpoint', 'AlchemyOS4', 'CageMachines.cls', '7.4.6', 'refuses', 'REQ-00016401', 'REQ-00016425', 'tcpProbe', 'AdCmdlets', 'MacNet', 'room~mac', 'No Mac was compared', 'ksh', 'AixNet', 'room~aix', 'REQ-00016623', 'ShellProgramDoor', 'MySqlFront', 'room~pump', 'IbmiOdbc', 'CWBSY0002', 'addTool', 'Os4LabTurns', 'PARTITION', 'ALC0021', 'pc~registry', 'Set-Service', 'ShellCursor', 'REQ-00016797', 'ERROR 1205', 'keep pushing the version', 'Os4MapperFront', 'MySqlForWindows', 'world~locals')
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
