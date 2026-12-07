/* Continuous SPEAR word-boundary search over committed phone-event graph.
   Native trie handles numerical search; native graph objects stay in ooRexx. */
::class SpearGraphTopicScorer public
::attribute model get
::method init
  expose model anchors cache neutral
  use strict arg model,verifiedEvidence=(.array~new)
  if \model~isA(.TopicModel) | \verifiedEvidence~isA(.array) then raise syntax 93.900 array('Native TopicModel and verified evidence array required')
  if verifiedEvidence~items>4096 then raise syntax 93.900 array('Anchor count bounds')
  /* Validate identity, time, provenance, overlap before entering native code. */
  check=.SpearFollowerState~new(model)
  anchors=.array~new
  do e over verifiedEvidence
    check=check~observe(e)
    anchors~append(e)
  end
  cache=.table~new
  neutral=model~session
::method evidence
  expose anchors
  return anchors~copy
::method contextAt private
  expose model anchors cache
  use strict arg ms
  if cache~hasIndex(ms) then return cache[ms]
  records=.array~new
  last=0
  /* Only evidence ending before this candidate's start is eligible.
     We never consume a proposed hypothesis as an anchor. */
  do e over anchors
    if e~endMs>ms then leave
    last=e~endMs
    if ms-e~endMs>120000 then iterate
    if records~items>=128 then records~delete(1)
    records~append(e)
  end
  ss=.SpearFollowerState~new(model,ms,records,last)~session
  if cache~items>=64 then cache~empty
  cache[ms]=ss
  return ss
::method annotate
  /* Called from the native trie at word closure, before beam pruning. */
  expose model neutral
  use strict arg word,ms
  numeric digits 18
  if \datatype(ms,'W') then raise syntax 93.900 array('Integer start required')
  if ms<0 then raise syntax 93.900 array('Negative word time')
  ss=self~contextAt(ms)
  form=model~form(word)
  senses=ss~senses(word)
  gain=0
  if model~background~hasIndex(word) & ss~evidence>0 then do
    baseline=neutral~wordScore(word)
    if baseline>0 then do
      factor=max(.125,min(8,ss~wordScore(word)/baseline))
      gain=(factor-1)/(factor+1)
    end
  end
  /* Return upstream TokenObservation with actual concept references. No
     acoustic confidence or fictitious text byte offset is assigned. */
  return .array~of(gain,.TokenObservation~new(form,senses,.false,word,.nil,'word'))

::class SpearGraphEvent public
::attribute startMs get
::attribute endMs get
::attribute phone get
::attribute variant get
::attribute selected get
::attribute acousticDelta get
::attribute eligible get
::attribute wordStartMs get
::attribute lexicalCost get
::attribute topicBonus get
::method init
  expose startMs endMs phone variant selected acousticDelta eligible observation wordStartMs lexicalCost topicBonus
  use strict arg row
  if \row~isA(.array) then raise syntax 93.900 array('Expected event row')
  if row~items\=11 then raise syntax 93.900 array('Event row width')
  startMs=row[1]; endMs=row[2]; phone=row[3]; variant=row[4]
  selected=row[5]; acousticDelta=row[6]; eligible=row[7]
  observation=row[8]; wordStartMs=row[9]; lexicalCost=row[10]; topicBonus=row[11]
  if observation\==.nil then do
    if \observation~isA(.TokenObservation) then raise syntax 93.900 array('Expected native TokenObservation')
    if wordStartMs==.nil | wordStartMs>startMs then raise syntax 93.900 array('Invalid word start')
  end
::method observation
  expose observation
  if observation==.nil then return .nil
  return .TokenObservation~new(observation~form,observation~senses~copy,observation~usedAsEvidence,observation~surface,observation~offset,observation~kind)

::class SpearGraphPath public
::attribute objective get
::method init
  expose events objective
  use strict arg row
  if \row~isA(.array) then raise syntax 93.900 array('Expected native path')
  if row~items\=2 then raise syntax 93.900 array('Path width')
  events=.array~new; objective=row[2]
  last=0
  do r over row[1]
    e=.SpearGraphEvent~new(r)
    if e~startMs\=last | e~endMs<=last then raise syntax 93.900 array('Incomplete event timeline')
    events~append(e)
    last=e~endMs
  end
::method events
  expose events
  return events~copy
::method sentence
  expose events
  words=.TopicSentence~new
  do e over events
    o=e~observation
    if o\==.nil then words~append(o)
  end
  return words
::method words
  expose events
  list=.array~new
  do e over events
    o=e~observation
    if o\==.nil then list~append(e)
  end
  return list

::class SpearSemanticGraph public
::method decode class
  use strict arg directory,graph,graphSha,scorer,options=(.array~of(64,2,.5,4,10,1.5,1,4))
  if \scorer~isA(.SpearGraphTopicScorer) then raise syntax 93.900 array('Native topic policy required')
  if \ .SpearPhonom~verifyModel(directory) then raise syntax 93.900 array('Model unverified')
  if .SpearAudio~sha256(graph)\==graphSha then raise syntax 93.900 array('Acoustic graph digest mismatch')
  if \options~isA(.array) then raise syntax 93.900 array('Options array required')
  paths=SpearPhonomSemanticDecode(directory,graph,scorer,options)
  answer=.array~new
  do path over paths
    answer~append(.SpearGraphPath~new(path))
  end
  return answer
::requires 'lib/phonom.cls'
::requires 'lib/topic_follower.cls'
