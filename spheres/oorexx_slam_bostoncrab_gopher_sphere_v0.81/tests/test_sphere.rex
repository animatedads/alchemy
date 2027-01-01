/* test_sphere.rex: structural check of the slam-bostoncrab sphere.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 3 December 2026 (v0.81: v0.110).
 * Shape taken from the rexxos-grid-plan sphere's test (Claude (Opus 5.5)).
 * No runtime or network needed.  Prints FAIL lines and one PASS or FAIL
 * summary; exit 0 only if all pass.
 * JSON objects come back from json.cls as directories: keys are read with []
 * (exact case), never hasEntry (which upper-cases). */
parse source . . me
root = filespec('location', me)'..'
sid = 'slam-bostoncrab'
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
call check integ['publish']['tree']['path'] = 'spheres/oorexx_slam_bostoncrab_gopher_sphere_v'sphere['version'], 'publish path carries the sphere version'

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
call check corpus['records']~items >= 8, 'continuity corpus has 8 or more records'

/* the load-bearing words must be present somewhere in the packs */
all = ''
call SysFileTree pack'/*.json', 'every.', 'FOS'
do i = 1 to every.0
  s = .stream~new(every.i)
  all = all s~charin(1, s~chars)
  s~close
end
needles = .array~of('Tom Dyer', 'Claude (Opus 5.5)', 'Meta Muse', 'Meta AI', 'v0.26', 'v0.27', 'v0.28', -
  'orders.words', 'end|n|verdict', 'CLEAR', 'AMBIGUOUS', 'NOT CHECKED', 'language neutral', -
  'lexicon_uk.src', 'two bytes', 'P5', 'scratch', '::RESOURCE', 'RexxPitfallChecker', 'module_version', -
  'C.nnnn', 'anchors.src', 'wn_map.words', 'import-first', 'REQ-00003421', 'boston-crab', 'Legal Effect', 'kind|n|message', 'module-version', 'fetch2', 'passive', 'story_mara', 'nounSense', 'conduct', 'anchors.src', 'before-import', 'check_reimport.sh', 'Barnaby', 'reasoning gap', 'story_barnaby2', 'story_rules.cls', 'HOLDS', 'unsupported', 'ACCESS', 'Gemini', 'story_barnaby3', 'story_barnaby4', 'unreadAt', 'story_pippa', 'Grok', 'story_rosie', 'NEVER', 'nosay', '*ditrans', 'hypo', 'story_gorgon', 'speech=after', 'readObservations', 'oewn:00955670-n', 'story_typhoon', 'E100', 'C.10000', 'flattened as late as possible', 'BostonReading', 'reading.json', 'YouTubeTranscript', '*idea', 'reading_view', 'sha256:', 'BostonLink', 'ExternalRef', 'REQ-00008675', 'Body Slam', 'bostonFastCrypto', 'oorexx_crypto_v0.8.6', 'presubmit_gate.rex', 'PRESUBMIT_GATE.json', 'MI emulator', 'wn_ili.words', 'ili:i40416', 'shipped files', 'BostonReadJob', 'readText', 'boston_read.scn', 'BostonMcpBroker', 'boston.orders', 'UNAUTHENTICATED', 'Meta Muse', 'REQ-00010931', 'unread front', 'ppOnly', 'duration', 'span-unit', '*linking', 'looked back at the bank', 'very-degree', 'testbox', 'isWhichWord', 'REQ-00012101', 'claims.cls', 'WIDENED', 'everywhere', 'scene=', 'passiveVerb', 'that-clause', 'unknownKinds', 'kindsTaken', 'statedName', 'share', 'boston.claims', 'eachOver', 'kindKey', 'joinParts', 'narrateIf', 'resolveShort', 'narrateWhen', 'lostWords', 'narrateWhich', 'narrateBare', 'nobodyFor', 'unnamedFor', 'plainForm', 'narrateAsked', 'narrateWhere', 'ofFirst', 'passedOver', 'openSlot', 'tooWide', 'whichTail', 'itsTime', 'timeThatIs', 'resolveCounted', 'sayAll', 'question', 'whPhrase', 'takeGap', 'askedClause', 'findThing', 'erBase', 'whereNoun', 'whereWord', 'likePhrase', 'dateAt', 'turnsRound', 'byWhat', 'phrasalFits', 'adjSense', 'cmpBase', 'senseByPatient', 'asBefore', 'narrate', 'phrasalFor', 'pronoun', 'thingKind', 'passiveVerb', 'carried', 'aged', 'senseByPatient', 'notHimself', 'reasonFor', 'unwash', 'holdDelta', 'pronoun')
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
