/* Architecture: Tom Dyer. Implementation: ChatGPT.
   Candidate-only sidecar bridge. Boston/SU remain unmodified. */
::requires 'KnowledgeField.cls'
::requires 'reading.cls'
::requires 'json.cls'

::class KnowledgeBostonBridge public
::method articleRef
  use strict arg ref
  if \ref~isInstanceOf(.KnowledgeReference) then raise syntax 93.900 array('Native article reference required')
  d = .Directory~new
  d['wikipedia'] = ref~source~wiki
  d['pageid'] = ref~pageId
  d['revision'] = ref~revisionId
  if ref~section \== '' then d['section'] = ref~section
  d['source_sha256'] = ref~source~digest
  d['digest_kind'] = ref~source~digestKind
  d['snapshot'] = ref~source~snapshot
  d['license'] = ref~source~license
  d['source_url'] = ref~source~sourceUrl
  return self~safeExternal('wikipedia',d)

::method wikidataRef
  use strict arg entity
  if \entity~isInstanceOf(.KnowledgeEntityRef) then raise syntax 93.900 array('Native world entity required')
  d = .Directory~new
  d['wikidata'] = entity~qid
  if entity~resolvedQid \== '' then d['resolved'] = entity~resolvedQid
  return self~safeExternal('wikidata',d)

/* A claim about one entity in one reading. The declared world role is
   evidence supplied by the proposer, not a verified Wikidata fact. */
::method candidateDenotes
  use strict arg reading, entityRef, world, article, by, score=''
  if \reading~isInstanceOf(.BostonReading) then raise syntax 93.900 array('Native reading required')
  if \entityRef~isInstanceOf(.BostonRef) then raise syntax 93.900 array('Native reading entity required')
  id = reading~id
  if id~left(7) \== 'sha256:' | id~length \= 71 | id~substr(8)~verify('0123456789abcdef') \= 0 then raise syntax 93.900 array('Reading identity required')
  if entityRef~kind \== 'entity' | entityRef~reading \== id then raise syntax 93.900 array('Entity outside this reading')
  if \reading~tree~hasIndex('entities') then raise syntax 93.900 array('Reading has no entities')
  if \reading~tree['entities']~hasIndex(entityRef~id) then raise syntax 93.900 array('Unregistered reading entity')
  if \world~isInstanceOf(.KnowledgeEntityRef) then raise syntax 93.900 array('Native world entity required')
  if world~role \== 'INDIVIDUAL' then raise syntax 93.900 array('Individual role assertion required')
  claim = .BostonLink~new('denotes',entityRef,self~wikidataRef(world),by,'candidate',score)
  claim~extra['source'] = self~articleRef(article)
  claim~extra['world_role'] = world~role
  self~labelScore(claim,score)
  return claim

/* Dual-key verified Boston identity is NOT a verified Wikidata match. */
::method candidateMatches
  use strict arg world, link, by, via='review-candidate', score=''
  if \world~isInstanceOf(.KnowledgeEntityRef) then raise syntax 93.900 array('Native world class required')
  if world~role \== 'CLASS' then raise syntax 93.900 array('Class role assertion required')
  if \link~isInstanceOf(.KnowledgeConceptLink) then raise syntax 93.900 array('Native concept link required')
  if link~status \== 'RESOLVED' then raise syntax 93.900 array('Unresolved concept identity')
  if \link~concept~isInstanceOf(.Concept) then raise syntax 93.900 array('Native Boston concept required')
  if via \== 'review-candidate' & via \== 'P8814' & via \== 'ILI' then raise syntax 93.900 array('Unsupported candidate origin')
  claim = .BostonLink~new('matches',self~wikidataRef(world),link~concept,by,'candidate',score)
  claim~extra['source'] = self~articleRef(link~reference)
  claim~extra['world_role'] = world~role
  claim~extra['via'] = via
  self~labelScore(claim,score)
  return claim

::method labelScore private
  use strict arg claim, score
  if score == '' then return
  if \score~datatype('N') | score <= 0 then raise syntax 93.900 array('Positive affinity required')
  claim~extra['score_kind'] = 'uncalibrated-lift'

/* Boston v0.47 relies on json.cls's automatic number inference.
   Refuse any non-exact scalar roundtrip, e.g. section '001', until
   the upstream typed-string path is fixed. Keep the original
   KnowledgeReference in the calling field; never silently coerce it. */
::method safeExternal private
  use strict arg kind,d
  ext = .ExternalRef~new(kind,d)
  raw = .json~fromJson(ext~makeJson)
  if \raw~isInstanceOf(.Directory) then raise syntax 93.900 array('External reference not serializable')
  do k over d~allIndexes
    if \raw~hasIndex(k) then raise syntax 93.900 array('Lost external identity field 'k)
    if raw[k] \== d[k] then raise syntax 93.900 array('Non-exact external identity field 'k)
  end
  return ext
