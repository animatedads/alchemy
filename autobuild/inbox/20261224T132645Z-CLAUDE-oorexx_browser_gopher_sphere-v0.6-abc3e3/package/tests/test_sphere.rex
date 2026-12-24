/* test_sphere.rex - structure of the oorexx-browser sphere, and that the files it
   describes are on main with the hashes it names. Architecture: Tom Dyer. Code:
   Claude (Opus 5.6), 23 Dec 2026, after the cornerman-teach sphere's test.   */
parse source . . me
root = filespec('location', me)'..'
fails = 0
repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
call check repo \= '', 'ALCHEMY_REPO_ROOT is set'
pack     = root'/packs/oorexx-browser'
sphere   = readJson(pack'/00-sphere.json')
policy   = readJson(pack'/01-access-policy.json')
corpus   = readJson(pack'/corpora/oorexx-browser.continuity.json')
profile  = readJson(root'/profiles/oorexx-browser.json')
manifest = readJson(root'/SOURCE_MANIFEST.json')
call check sphere['id'] == 'oorexx-browser' & sphere['kind'] == 'sphere', 'sphere id and kind'
call check profile['packs']~hasItem('packs/oorexx-browser'), 'profile names the pack'
call check policy['id'] == sphere['access_policy'], 'access policy matches the sphere'
do rule over policy['rules']
  call check \rule['actions']~hasItem('write'), 'access policy grants no write'
end
call check corpus['records']~items >= 8, 'continuity records'
sections = .set~new
do s over sphere['sections']
  sections~put(s['id'])
end
pins = .set~new
do key over manifest['sources']~allIndexes
  src = manifest['sources'][key]
  pins~put(src['artifact'] src['sha256'])
  call check sha256(repo'/'src['artifact']) == src['sha256'], 'on main with this hash:' src['artifact']
end
articles = .directory~new
call SysFileTree pack'/articles/*.json', 'files.', 'FO'
do i = 1 to files.0
  name = filespec('name', files.i)
  articles[name~left(name~length - 5)] = readJson(files.i)
end
call check articles~items = sphere['start_here']~items, 'every article is in start_here'
do name over articles~allIndexes
  a = articles[name]
  call check a['id'] == name & a['sphere'] == 'oorexx-browser' & a['kind'] == 'article', name': id, sphere, kind'
  call check sections~hasIndex(a['section']), name': section exists'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, name': invariants and provenance'
  call check a['authority']~pos('Tom Dyer') > 0 & a['authority']~pos('written by Claude (') > 0, name': authority'
  do p over a['provenance']
    call check pins~hasIndex(p['artifact'] p['sha256']), name': provenance is in the manifest'
  end
  do r over a['related']
    call check articles~hasIndex(r), name': related' r 'exists'
  end
end
do entry over sphere['start_here']
  call check articles~hasIndex(entry), 'start_here' entry 'exists'
end
if fails = 0 then say 'PASS oorexx-browser sphere:' articles~items 'articles,' manifest['sources']~items 'files on main with their hashes'
else say 'FAIL oorexx-browser sphere:' fails 'check(s)'
exit (fails > 0)
check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say 'FAIL' label
  end
  return
sha256: procedure
  use arg path
  out = .array~new
  address system 'sha256sum "'path'"' with output using (out) error using (.array~new)
  if out~items = 0 then return ''
  return out[1]~word(1)
readJson: procedure
  use arg path
  return .json~fromJsonFile(path)
::requires 'json.cls'
