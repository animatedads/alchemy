/* test_sphere.rex: structural check of the plan42 sphere 0.2.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), plan42-harvest chat, 19 Dec 2026.
 * Original sphere (0.1, articles 00-44): ChatGPT.  No runtime or network needed.
 * Prints FAIL lines and one PASS/FAIL summary; exit 0 only if all checks pass.
 * JSON objects come back from json.cls as directories: keys are read with []
 * (exact case), never hasEntry (pitfall P6). */
parse source . . me
root = filespec('location', me)'..'
fails = 0

sphere = readJson(root'/packs/plan42/00-sphere.json')
call check sphere['id'] = 'plan42' & sphere['kind'] = 'sphere', 'sphere id and kind'
call check sphere['version'] = '0.75', 'sphere version 0.75'

call SysFileTree root'/packs/plan42/*.json', 'files.', 'FO'
ids = .directory~new
articles = .directory~new
do i = 1 to files.0
  doc = readJson(files.i)
  call check doc~hasIndex('id') & doc~hasIndex('kind'), filespec('name', files.i)': has id and kind'
  if \doc~hasIndex('id') then iterate
  call check \ids~hasIndex(doc['id']), doc['id']': id is unique'
  ids[doc['id']] = doc
  if doc['kind'] = 'article' then do
    articles[doc['id']] = doc
    call check doc['sphere'] = 'plan42', doc['id']': names sphere plan42'
    call check doc~hasIndex('title') & doc~hasIndex('summary'), doc['id']': title and summary'
  end
end
call check articles~items >= 44, 'at least 44 articles ('articles~items')'

do entry over sphere['start_here']
  call check articles~hasIndex(entry), 'start_here' entry 'exists'
end

/* the 0.2 articles: credits, invariants, pinned evidence, related ids */
do name over .array~of('plan42.core-dev9-dev13', 'plan42.conformance', 'plan42.validate-and-contract', 'plan42.version-sequence', 'plan42.spec-1-4', 'plan42.spec-1-5', 'plan42.spec-1-6', 'plan42.spec-1-7', 'plan42.spec-1-8', 'plan42.c-route-dev24', 'plan42.spec-1-9', 'plan42.c-literals-dev26', 'plan42.compatibility-dev27', 'plan42.spec-1-10', 'plan42.effects-dev29', 'plan42.loops-dev30', 'plan42.memset-dev31', 'plan42.conditional-dev32')
  call check articles~hasIndex(name), name 'exists'
  if \articles~hasIndex(name) then iterate
  a = articles[name]
  call check a['authority']~pos('Tom Dyer') > 0 & a['authority']~pos('Claude (Opus 5.5)') > 0 & a['authority']~pos('ChatGPT') > 0, name': credits architecture, Claude and ChatGPT'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, name': invariants and provenance'
  do p over a['provenance']
    call check length(p['sha256']) = 64 & verify(p['sha256'], '0123456789abcdef') = 0, name': sha256 is 64 hex'
    call check p['artifact']~pos('packages/plan42_alchemy_bridge_v0.1-dev') = 1, name': evidence is in a published package'
  end
  do r over a['related']
    call check articles~hasIndex(r), name': related' r 'exists'
  end
end

/* 0.22: the statements articles; their evidence is in plan42_statements */
do name over .array~of('plan42.statements-dev1', 'plan42.statements-shapes', 'plan42.statements-clarify', 'plan42.statements-models', 'plan42.statements-rules', 'plan42.statements-screens-objc')
  call check articles~hasIndex(name), name 'exists'
  if \articles~hasIndex(name) then iterate
  a = articles[name]
  call check a['authority']~pos('Tom Dyer') > 0 & a['authority']~pos('Claude (Fable 5.2)') > 0 & a['authority']~pos('ChatGPT') > 0, name': credits architecture, Claude and ChatGPT'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, name': invariants and provenance'
  do p over a['provenance']
    call check length(p['sha256']) = 64 & verify(p['sha256'], '0123456789abcdef') = 0, name': sha256 is 64 hex'
    call check p['artifact']~pos('packages/plan42_statements_v0.1-dev6/') = 1, name': evidence is in the published package'
  end
  do r over a['related']
    call check articles~hasIndex(r), name': related' r 'exists'
  end
end

/* 0.75: the file capabilities */
call check articles~hasIndex('plan42.spec-1-14'), 'plan42.spec-1-14 exists'
if articles~hasIndex('plan42.spec-1-14') then do
  a = articles['plan42.spec-1-14']
  call check a['authority']~pos('Tom Dyer') > 0 & a['authority']~pos('Claude (Sonnet 5.6)') > 0, 'spec-1-14: credits'
  call check a['invariants']~items > 0 & a['provenance']~items > 0, 'spec-1-14: invariants and provenance'
  do p over a['provenance']
    call check length(p['sha256']) = 64 & verify(p['sha256'], '0123456789abcdef') = 0, 'spec-1-14: sha256 is 64 hex'
    call check p['artifact']~pos('packages/plan42_alchemy_bridge_v0.1-dev36/') = 1, 'spec-1-14: evidence is in the published package'
  end
  do r over a['related']
    call check articles~hasIndex(r), 'spec-1-14: related' r 'exists'
  end
end

/* updated 0.1 articles keep their original text and carry the dev12 status */
do name over .array~of('plan42.backend.bash', 'plan42.backend.c', 'plan42.backend.oorexx', 'plan42.spec-validation')
  a = articles[name]
  call check a~hasIndex('status_dev12') & a['updated_by']~pos('ChatGPT') > 0, name': dev12 status added, original credited'
end
ki = articles['plan42.known-issues']
seen = .set~new
do issue over ki['issues']
  seen~put(issue['id'])
end
call check seen~hasIndex('BUG-001') & seen~hasIndex('BUG-005') & seen~hasIndex('BUG-006') & seen~hasIndex('BUG-007'), 'known issues keep BUG-001..005 and add BUG-006, BUG-007'

all = ''
do i = 1 to files.0
  s = .stream~new(files.i)
  all = all s~charin(1, s~chars)
  s~close
end
do needle over .array~of('plan42c.py --validate', 'contract_status', 'deliverable', 'never print', 'REFUSED', -
    'unknown_capabilities', 'plan42_alchemy_bridge_v0.1-dev17', '1.3-candidate', 'retired', 'one generator per language', -
    'plan42_alchemy_bridge_v0.1-dev19', 'addr_of', 'trunc_div', 'preferred.string', 'field_problems', 'BUG-012', -
    'plan42_alchemy_bridge_v0.1-dev20', 'do_while', 'label_problems', 'BUG-016', -
    'plan42_alchemy_bridge_v0.1-dev21', 'BLOCK and LEAVE', 'union', 'BUG-021', -
    'plan42_alchemy_bridge_v0.1-dev22', 'augmented', 'bind:false', 'BUG-029', -
    'plan42_alchemy_bridge_v0.1-dev23', 'posonly', 'entry_node', 'BUG-037', -
    'plan42_alchemy_bridge_v0.1-dev24', 'p42g', 'Rexxmas', 'BUG-044', -
    'plan42_alchemy_bridge_v0.1-dev25', 'P42EXIT', 'stderr', 'BUG-046', -
    'plan42_alchemy_bridge_v0.1-dev26', 'evaluator', 'BUG-048', -
    'plan42_alchemy_bridge_v0.1-dev27', 'invalid_spec', 'BUG-049', -
    'plan42_alchemy_bridge_v0.1-dev28', 'preferred.c.bytes', 'p42_cmp', 'BUG-055', -
    'plan42_alchemy_bridge_v0.1-dev29', 'x__2', 'BUG-056', -
    'plan42_alchemy_bridge_v0.1-dev30', 'n_rec', 'BUG-057', -
    'plan42_alchemy_bridge_v0.1-dev31', 'c_memset.c', -
    'plan42_alchemy_bridge_v0.1-dev32', 'shunget', 'BUG-058', -
    'plan42_statements_v0.1-dev6', 'is backed by', 'oorexx_logging', 'divided by', 'RulesDecide', 'NSError', 'screen_check.rex', 'I cannot say', 'Clarify N: K.', 'thinking.rex')
  call check all~caselessPos(needle) > 0, 'packs mention' needle
end

if fails = 0 then say 'PASS plan42 sphere 0.75:' articles~items 'articles,' ids~items 'documents'
else say 'FAIL plan42 sphere 0.75:' fails 'check(s) failed'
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
