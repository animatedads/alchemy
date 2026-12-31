/* test_sphere.rex: structural check of the rx2cpp sphere (no Gopher, no network).
 * Architecture of rx2cpp: Tom Dyer.  Coding: Claude (Opus 5.5), 4 December 2026 (v0.7), 5 December 2026 (v0.8, v0.9), 7 December 2026 (v0.10), 8 December 2026 (v0.11), 11 December 2026 (v0.12, v0.13, v0.14), 19 December 2026 (v0.15, v0.16), 23 December 2026 (v0.17), 24 December 2026 (v0.18, v0.19), 25 December 2026 (v0.20), 26 December 2026 (v0.21, v0.22), 27 December 2026 (v0.23, v0.24), 29 December 2026 (v0.25, v0.26), 31 December 2026 (v0.27), Claude (Sonnet 5.6), 31 December 2026 (v0.28).
 * Shape taken from the slam-bostoncrab sphere's test (Claude (Opus 5.5)).
 * Prints FAIL lines and one PASS or FAIL summary; exit 0 only if all pass.
 * JSON objects come back from json.cls as directories: keys are read with [] (exact case). */
parse source . . me
root = filespec('location', me)'..'
sid = 'rx2cpp'
pack = root'/packs/'sid
artifact = 'rx2cpp-bd690ab9.zip'
branchArtifact = 'rx2cpp-ee63e78c.zip'
branchSha = 'd353485ca9f48823b15883f242e718227dc863a5ab188e1142edfe3fc77fc32a'
sha = '598c7ad640b57179dd41d52f61a8209f847972ab444ce587d9468f104ac5ab64'
fails = 0

sphere  = readJson(pack'/00-sphere.json')
policy  = readJson(pack'/01-access-policy.json')
profile = readJson(root'/profiles/'sid'.json')
integ   = readJson(root'/integration.json')

call check sphere['id'] = sid, 'sphere id'
call check sphere['kind'] = 'sphere', 'sphere kind'
call check policy['id'] = sphere['access_policy'], 'access policy matches the sphere'
writes = 0
do rule over policy['rules']
  if rule['actions']~hasItem('write') then writes = writes + 1
end
call check writes = 0, 'access policy grants no write'
call check profile['id'] = sid, 'profile id'
call check profile['version'] = sphere['version'], 'profile version is the sphere version'
call check profile['packs']~hasItem('packs/'sid), 'profile names packs/'sid
call check integ['package']['kind'] = 'sphere', 'integration kind is sphere'
call check integ['publish']['tree']['path'] = 'spheres/rx2cpp_compiler_sphere_v'sphere['version'], 'publish path carries the sphere version'

sections = .set~new
do s over sphere['sections']
  sections~put(s['id'])
end

call SysFileTree pack'/articles/*.json', 'files.', 'FO'
articles = .directory~new
do i = 1 to files.0
  aname = filespec('name', files.i)
  aname = left(aname, length(aname) - 5)
  articles[aname] = readJson(files.i)
end
call check articles~items = 16, '16 articles ('articles~items')'
do id over sphere['start_here']
  call check articles~hasIndex(id), 'start_here' id 'exists'
end
provs = 0
do aname over articles~allIndexes
  art = articles[aname]
  call check art['id'] = aname, aname': id is the file name'
  call check art['sphere'] = sid, aname': sphere'
  call check art['kind'] = 'article', aname': kind'
  call check art['version'] = sphere['version'], aname': version'
  call check sections~hasIndex(art['section']), aname': section exists'
  call check art['summary']~length > 200 & art['summary']~length <= 1200, aname': summary 200-1200 characters'
  call check art['invariants']~items > 0, aname': has invariants'
  call check art['provenance']~items > 0, aname': has provenance'
  do p over art['provenance']
    provs = provs + 1
    if aname == 'rx2cpp.branch-work' then call check p['artifact'] = branchArtifact & p['sha256'] = branchSha, aname': provenance names' branchArtifact
    else call check p['artifact'] = artifact & p['sha256'] = sha, aname': provenance names' artifact
    call check p['member']~startsWith('oorexx2cpp/'), aname': member inside the archive folder'
    if p~hasIndex('line_start') then
      call check p['line_start'] >= 1 & p['line_end'] >= p['line_start'], aname': line range' p['member']
  end
end
call check provs = 307, '307 provenance entries ('provs')'

do cid over .array~of('rx2cpp.lessons', 'rx2cpp.continuity')
  c = readJson(pack'/corpora/'cid'.json')
  call check c['id'] = cid & c['version'] = sphere['version'], cid': id and version'
  call check c['records']~items > 10, cid': records ('c['records']~items')'
end

address system 'cd "'root'" && sha256sum -c --quiet qualification/MANIFEST.sha256'
call check rc = 0, 'qualification/MANIFEST.sha256 matches every file'

if fails = 0 then do
  say 'PASS rx2cpp sphere v'sphere['version']': structure, provenance pins and manifest'
  exit 0
end
say 'FAIL rx2cpp sphere:' fails 'check(s) failed'
exit 1

check: procedure expose fails
  use arg ok, what
  if \ok then do
    fails = fails + 1
    say 'FAIL' what
  end
  return

readJson: procedure
  use arg path
  s = .stream~new(path)
  text = s~charin(1, s~chars)
  s~close
  return .json~new~fromJson(text)

::requires 'json.cls'
