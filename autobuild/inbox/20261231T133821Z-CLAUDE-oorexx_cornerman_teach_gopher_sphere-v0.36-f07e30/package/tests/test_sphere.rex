/* test_sphere.rex: structural and continuity check of the cornerman-teach sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 25 November 2026; this copy for
 * cornerman-teach, Claude (Opus 5.5), 19 Dec 2026; v0.2 needles 19 Dec 2026 (adds: every pinned artifact exists
 * under ALCHEMY_REPO_ROOT; the test fails if ALCHEMY_REPO_ROOT is unset).
 * No runtime or network needed.  Prints PASS or FAIL lines; exit 0 only if all pass.
 * Note: JSON objects come back from json.cls as directories, so keys are read
 * with [] (exact case), never hasEntry (which uppercases: pitfall P6). */
parse source . . me
root = filespec('location', me)'..'
fails = 0

repo = value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
call check repo \= '', 'ALCHEMY_REPO_ROOT is set'

sphere   = readJson(root'/packs/cornerman-teach/00-sphere.json')
profile  = readJson(root'/profiles/cornerman-teach.json')
policy   = readJson(root'/packs/cornerman-teach/01-access-policy.json')
manifest = readJson(root'/SOURCE_MANIFEST.json')
corpus   = readJson(root'/packs/cornerman-teach/corpora/cornerman-teach.continuity.json')

call check sphere['id'] = 'cornerman-teach' & sphere['kind'] = 'sphere', 'sphere id and kind'
call check profile['id'] = 'cornerman-teach' & profile['packs']~hasItem('packs/cornerman-teach'), 'profile names packs/cornerman-teach'
call check policy['id'] = sphere['access_policy'], 'access policy matches the sphere'
writes = 0
do rule over policy['rules']
  if rule['actions']~hasItem('write') then writes = writes + 1
end
call check writes = 0, 'access policy grants no write'

sections = .set~new
do s over sphere['sections']; sections~put(s['id']); end
shas = .set~new
do key over manifest['sources']~allIndexes
  src = manifest['sources'][key]
  shas~put(src['artifact'] src['sha256'])
  if repo \= '' then call check SysFileExists(repo'/'src['artifact']), 'pinned artifact exists:' src['artifact']
end
call check manifest['sources']~items >= 24, 'at least 10 pinned sources'

call SysFileTree root'/packs/cornerman-teach/articles/*.json', 'files.', 'FO'
articles = .directory~new
do i = 1 to files.0
  name = filespec('name', files.i)
  name = left(name, length(name) - 5)
  articles[name] = readJson(files.i)
end
call check articles~items >= 12, 'at least 8 articles ('articles~items')'
do name over articles~allIndexes
  a = articles[name]
  call check a['id'] = name & a['sphere'] = 'cornerman-teach' & a['kind'] = 'article', name': id, sphere, kind'
  call check sections~hasIndex(a['section']), name': section exists'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, name': invariants and provenance'
  call check a['authority']~pos('Tom Dyer') > 0 & (a['authority']~pos('written by Claude (') > 0 | a['authority']~pos('Claude (Opus 5.5)') > 0), name': authority names architect and writer'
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
call check corpus['sphere'] = 'cornerman-teach' & corpus['kind'] = 'corpus' & corpus['records']~items >= 8, 'continuity corpus has 8 or more records'

/* the design's load-bearing words must be present somewhere in the packs */
all = ''
call SysFileTree root'/packs/*.json', 'every.', 'FOS'
do i = 1 to every.0
  s = .stream~new(every.i); all = all s~charin(1, s~chars); s~close
end
needles = .array~of('ct.wlu', 'TEACH.LOOKUPS', 'ct.localmcp', 'WA01', 'ct.webnotes', 'DT01', 'ct.notes', 'KEEP_OUT_BROKEN', 'ct.keepout', 'NEVER_ENTER', 'CmTeachCtxSpace', 'bodyJson', 'ct.recording', 'RECORDING_OFF', 'ct.plugin', 'INSPECT_AFTER_VERIFY', 'ct.interface', 'Atkinson Hyperlegible', 'oorexx_cornerman_teach', 'SCRUB=NOT_WIRED', 'REQ-00013313', 'Grok Bot', 'platform neutral', 'pure Java', 'DevTools', 'WebDriver BiDi', 'PowerShell', 'pty4j', 'ConPTY', -
  'CONFIRM', 'NEVER', 'ASK', 'PROFILE', 'CONSTANT', 'NEEDS_RETEACH', 'suggested-by-model', 'teach.for', 'teach.propose', -
  'PAGE-DERIVED', 'POLICY_INSTRUCTION', 'PURPOSE_FORBIDDEN', '127.0.0.1', 'Origin', 'echo off', '<SECRET>', 'shell=False', -
  'rehearse-first', 'Virtual PC', 'Cornerman Record', 'REQ-00013085', 'TT20', 'SEALED', 'TT27', 'push-to-talk', 'Vosk', 'CAPTURED_NOT_SEALED', '0379a5f4', 'TT36', 'AES-256-GCM', 'Ed25519', 'cornerman.teach.sync/1', 'Flatpak', 'UNCERTAIN', '16e1ef')
do needle over needles
  call check all~pos(needle) > 0, 'packs mention' needle
end
q = .stream~new(root'/qualification/QUALIFICATION.md'); text = q~charin(1, q~chars); q~close
call check text~pos('NOT QUALIFIED') > 0, 'qualification says NOT QUALIFIED'

if fails = 0 then say 'PASS cornerman-teach sphere:' articles~items 'articles,' corpus['records']~items 'continuity records,' manifest['sources']~items 'pinned sources'
else say 'FAIL cornerman-teach sphere:' fails 'check(s) failed'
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
