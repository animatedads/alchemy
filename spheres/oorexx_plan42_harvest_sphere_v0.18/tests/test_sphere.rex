/* test_sphere.rex: structural and continuity check of the plan42-harvest sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 25 November 2026 (first copy); free-coder copy
 * 17 Dec 2026; this plan42-harvest copy and its needles Claude (Opus 5.5), plan42-harvest chat, 18 Dec 2026.
 * No runtime or network needed.  Prints PASS or FAIL lines; exit 0 only if all pass.
 * Note: JSON objects come back from json.cls as directories, so keys are read
 * with [] (exact case), never hasEntry (which uppercases: pitfall P6). */
parse source . . me
root = filespec('location', me)'..'
fails = 0

sphere   = readJson(root'/packs/plan42-harvest/00-sphere.json')
profile  = readJson(root'/profiles/plan42-harvest.json')
policy   = readJson(root'/packs/plan42-harvest/01-access-policy.json')
manifest = readJson(root'/SOURCE_MANIFEST.json')
corpus   = readJson(root'/packs/plan42-harvest/corpora/plan42-harvest.continuity.json')
pins     = readJson(root'/packs/plan42-harvest/corpora/plan42-harvest.target-pins.json')

call check sphere['id'] = 'plan42-harvest' & sphere['kind'] = 'sphere', 'sphere id and kind'
call check profile['id'] = 'plan42-harvest' & profile['packs']~hasItem('packs/plan42-harvest'), 'profile names packs/plan42-harvest'
call check policy['id'] = sphere['access_policy'], 'access policy matches the sphere'
writes = 0
do rule over policy['rules']
  if rule['actions']~hasItem('write') then writes = writes + 1
end
call check writes = 0, 'access policy grants no write'

sections = .set~new
do s over sphere['sections']
  sections~put(s['id'])
end
shas = .set~new
do key over manifest['sources']~allIndexes
  shas~put(manifest['sources'][key]['artifact'] manifest['sources'][key]['sha256'])
end
call check manifest['sources']~items >= 8, 'at least 8 pinned sources'

call SysFileTree root'/packs/plan42-harvest/articles/*.json', 'files.', 'FO'
articles = .directory~new
do i = 1 to files.0
  name = filespec('name', files.i)
  name = left(name, length(name) - 5)
  articles[name] = readJson(files.i)
end
call check articles~items >= 9, 'at least 9 articles ('articles~items')'
do name over articles~allIndexes
  a = articles[name]
  call check a['id'] = name & a['sphere'] = 'plan42-harvest' & a['kind'] = 'article', name': id, sphere, kind'
  call check sections~hasIndex(a['section']), name': section exists'
  call check a['authority']~pos('Tom Dyer') > 0 & a['authority']~pos('Claude (Opus 5.5)') > 0, name': credits architecture and writer'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, name': invariants and provenance'
  if a['section'] \== 'use' then do
    marked = 0
    do k over .array~of('decided', 'proposed', 'open')
      if a~hasIndex(k) then marked = marked + 1
    end
    call check marked > 0, name': marks decided, proposed or open'
  end
  do p over a['provenance']
    call check verify(p['sha256'], '0123456789abcdef') = 0 & length(p['sha256']) = 64, name': sha256 is 64 hex'
    call check shas~hasIndex(p['artifact'] p['sha256']), name': provenance pinned in SOURCE_MANIFEST'
  end
  do r over a['related']
    call check articles~hasIndex(r), name': related' r 'exists'
  end
end
do entry over sphere['start_here']
  call check articles~hasIndex(entry), 'start_here' entry 'exists'
end
call check corpus['sphere'] = 'plan42-harvest' & corpus['kind'] = 'corpus' & corpus['records']~items >= 8, 'continuity corpus has 8 or more records'
call check corpus~hasIndex('id') & corpus~hasIndex('title'), 'continuity corpus has id and title (sphere server needs both)'
call check pins~hasIndex('id') & pins~hasIndex('title'), 'target-pins corpus has id and title'
pinned = 0
do r over pins['records']
  if r['status'] = 'PINNED' then do
    pinned = pinned + 1
    call check length(r['commit']) = 40, r['target']': pinned commit is a full hash'
    call check r['gate'] = 'STRUCTURAL', r['target']': pinned only when the gate is STRUCTURAL'
  end
end
call check pinned >= 40, 'at least 40 pinned targets ('pinned')'

all = ''
call SysFileTree root'/packs/*.json', 'every.', 'FOS'
do i = 1 to every.0
  s = .stream~new(every.i)
  all = all s~charin(1, s~chars)
  s~close
end
do needle over .array~of('plan42 - language - sample', 'plan42 - language - normalised', 'concrete_plan42', 'backend-gap', -
    'STRUCTURAL', 'BEHAVIOUR', 'py2plan42', 'anti-unification', 'oorexx_logging', 'Foreign Runtime', 'pinned', 'uMI')
  call check all~pos(needle) > 0, 'packs mention' needle
end
q = .stream~new(root'/qualification/QUALIFICATION.md')
text = q~charin(1, q~chars)
q~close
call check text~pos('NOT QUALIFIED') > 0, 'qualification says NOT QUALIFIED'

if fails = 0 then say 'PASS plan42-harvest sphere:' articles~items 'articles,' corpus['records']~items 'continuity records,' pins['records']~items 'target pins,' manifest['sources']~items 'pinned sources'
else say 'FAIL plan42-harvest sphere:' fails 'check(s) failed'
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
