/* test_sphere.rex: structural and continuity check of the rexxos-crexx-mi sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), cREXX MI chat, 17-19 Dec 2026; from the grid emulator sphere's
 * test_sphere.rex (Claude (Opus 5.5), grid chat).
 * No runtime or network needed.  Prints PASS or FAIL lines; exit 0 only if all pass.
 * JSON objects come back from json.cls as directories, so keys are read with [] (exact case). */
parse source . . me
root = filespec('location', me)'..'
sid = 'rexxos-crexx-mi'
fails = 0

sphere   = readJson(root'/packs/'sid'/00-sphere.json')
profile  = readJson(root'/profiles/'sid'.json')
policy   = readJson(root'/packs/'sid'/01-access-policy.json')
manifest = readJson(root'/SOURCE_MANIFEST.json')
corpus   = readJson(root'/packs/'sid'/corpora/'sid'.continuity.json')

call check sphere['id'] = sid & sphere['kind'] = 'sphere', 'sphere id and kind'
call check profile['id'] = sid & profile['packs']~hasItem('packs/'sid), 'profile names packs/'sid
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
  shas~put(manifest['sources'][key]['artifact'] manifest['sources'][key]['sha256'])
end
call check manifest['sources']~items >= 6, 'at least 6 pinned sources'

call SysFileTree root'/packs/'sid'/articles/*.json', 'files.', 'FO'
articles = .directory~new
do i = 1 to files.0
  name = filespec('name', files.i)
  name = left(name, length(name) - 5)
  articles[name] = readJson(files.i)
end
call check articles~items >= 7, 'at least 7 articles ('articles~items')'
do name over articles~allIndexes
  a = articles[name]
  call check a['id'] = name & a['sphere'] = sid & a['kind'] = 'article', name': id, sphere, kind'
  call check sections~hasIndex(a['section']), name': section exists'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, name': invariants and provenance'
  call check a['authority']~pos('Tom Dyer') > 0 & a['authority']~pos('Claude (Opus 5.5)') > 0, name': credits architecture and coding'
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
call check corpus['sphere'] = sid & corpus['kind'] = 'corpus' & corpus['records']~items >= 8, 'continuity corpus has 8 or more records'

/* the design's load-bearing words must be present somewhere in the packs */
all = ''
call SysFileTree root'/packs/*.json', 'every.', 'FOS'
do i = 1 to every.0
  s = .stream~new(every.i); all = all s~charin(1, s~chars); s~close
end
do needle over .array~of('cdeee3f', '4457edbaea4a90506fb82e6a2227a8358cb62f22379d27c8c1589b7f6be33a06', 'runner=crexx', -
    'GRID_MI_RUNNER_CREXX', 'noshell', 'each committed once', 'AUDIT SPLIT', 'REVIVE', 'RTO_FENCED', 'QGRAPH1', -
    'QFCHUNK', 'bin2x', 'bin/providers', 'RFC 4231', 'RFC 8439', 'XTP over IP', 'dev51', 'Adrian Sutherland', -
    'x2bin', 'UNICODE_ERROR', 'standby_crexx_utf8', '<idiv>', 'numeric_classic', 'dev58', 'ENVELOPE_DECODE_FAILED', 'QUORUM LOST', 'GRID_WORK')
  call check all~pos(needle) > 0, 'packs mention' needle
end
q = .stream~new(root'/qualification/QUALIFICATION.md'); text = q~charin(1, q~chars); q~close
call check text~pos('NOT QUALIFIED') > 0, 'qualification says NOT QUALIFIED'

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
