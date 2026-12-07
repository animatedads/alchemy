/* SPEAR dev11: persistent, typed, in-process semantic interface.
   This reference provider is NOT a trained Topic Follower model. */
::class SpearConcept public
::attribute graphId get
::attribute id get
::attribute label get
::attribute kind get
::method init
  expose graphId id label kind
  use strict arg graphId,id,label,kind
  if graphId=='' | id=='' | label=='' then raise syntax 93.900 array('Empty concept identity')
  if kind\=='SUBJECT' & kind\=='GENRE' then raise syntax 93.900 array('Concept kind')

::class SpearConceptLink public
::attribute source get
::attribute target get
::attribute weight get
::method init
  expose source target weight
  use strict arg source,target,weight
  if \source~isA(.SpearConcept) | \target~isA(.SpearConcept) then raise syntax 93.900 array('Concept endpoints required')
  if source==target | source~graphId\==target~graphId then raise syntax 93.900 array('Invalid concept edge')
  if \datatype(weight,'N') then raise syntax 93.900 array('Invalid edge weight')
  if weight<=0 | weight>1 then raise syntax 93.900 array('Edge weight bounds')

::class SpearLexicalSense public
::attribute concept get
::attribute id get
::attribute word get
::method init
  expose concept id word
  use strict arg concept,id,word
  if \concept~isA(.SpearConcept) then raise syntax 93.900 array('Concept object required')
  if id=='' | word=='' | words(word)\=1 | word\==word~lower then raise syntax 93.900 array('Invalid lexical sense')

::class SpearTopicGraph public
::attribute id get
::method init
  expose id concepts senseIds links byWord
  use strict arg id,conceptList,edgeList,senseList
  if id=='' then raise syntax 93.900 array('Graph identity required')
  if \conceptList~isA(.array) | \edgeList~isA(.array) | \senseList~isA(.array) then raise syntax 93.900 array('Graph arrays required')
  concepts=.directory~new; senseIds=.directory~new; links=.identityTable~new; byWord=.directory~new
  do c over conceptList
    if \c~isA(.SpearConcept) then raise syntax 93.900 array('Concept object required')
    if c~graphId\==id | concepts~hasIndex(c~id) then raise syntax 93.900 array('Duplicate or foreign concept')
    concepts[c~id]=c; links[c]=.array~new
  end
  do e over edgeList
    if \e~isA(.SpearConceptLink) then raise syntax 93.900 array('Edge object required')
    if \self~containsConcept(e~source) | \self~containsConcept(e~target) then raise syntax 93.900 array('Foreign edge')
    do prior over links[e~source]
      if prior~target==e~target then raise syntax 93.900 array('Duplicate edge')
    end
    links[e~source]~append(e)
  end
  do s over senseList
    if \s~isA(.SpearLexicalSense) then raise syntax 93.900 array('Sense object required')
    if \self~containsConcept(s~concept) | senseIds~hasIndex(s~id) then raise syntax 93.900 array('Duplicate or foreign sense')
    senseIds[s~id]=s
    if \byWord~hasIndex(s~word) then byWord[s~word]=.array~new
    byWord[s~word]~append(s)
  end
::method containsConcept
  expose concepts
  use strict arg c
  if \c~isA(.SpearConcept) then return .false
  return concepts[c~id]==c
::method containsSense
  expose senseIds
  use strict arg s
  if \s~isA(.SpearLexicalSense) then return .false
  return senseIds[s~id]==s
::method sensesFor
  expose byWord
  use strict arg word
  if \byWord~hasIndex(word) then return .array~new
  return byWord[word]~copy
::method outgoing
  expose links
  use strict arg c
  if \self~containsConcept(c) then raise syntax 93.900 array('Foreign concept')
  return links[c]~copy

::class SpearTopicEvidence public
::attribute sense get
::attribute startMs get
::attribute endMs get
::attribute strength get
::attribute provenance get
::method init
  expose sense startMs endMs strength provenance
  use strict arg sense,startMs,endMs,strength,provenance
  if \sense~isA(.SpearLexicalSense) then raise syntax 93.900 array('Evidence needs a sense object')
  if \datatype(startMs,'W') | \datatype(endMs,'W') then raise syntax 93.900 array('Evidence time is integer ms')
  if startMs<0 | endMs<=startMs then raise syntax 93.900 array('Invalid evidence time')
  if \datatype(strength,'N') then raise syntax 93.900 array('Invalid evidence strength')
  if strength<=0 | strength>1 then raise syntax 93.900 array('Evidence strength bounds')
  /* Only upstream verified evidence may anchor a concept. A Phonom guess
     or the topic ranker's own preferred candidate is NOT evidence. */
  if provenance\=='INDEPENDENT-ACOUSTIC-SENSE' & provenance\=='EXTERNAL-CONFIRMATION' then raise syntax 93.900 array('Speculative evidence prohibited')

::class SpearTopicState public
::attribute graph get
::attribute timeMs get
::attribute lastEvidenceEnd get
::method init
  expose graph timeMs observations lastEvidenceEnd
  use strict arg graph,timeMs=0,records=(.array~new),lastEvidenceEnd=0
  if \graph~isA(.SpearTopicGraph) | \records~isA(.array) then raise syntax 93.900 array('Invalid state objects')
  if \datatype(timeMs,'W') | \datatype(lastEvidenceEnd,'W') then raise syntax 93.900 array('Invalid state clock')
  if timeMs<0 | lastEvidenceEnd<0 | lastEvidenceEnd>timeMs then raise syntax 93.900 array('Invalid state time')
  if records~items>128 then raise syntax 93.900 array('Evidence count bounds')
  observations=.array~new; priorEnd=0
  do e over records
    if \e~isA(.SpearTopicEvidence) then raise syntax 93.900 array('Expected evidence object')
    if \graph~containsSense(e~sense) | e~startMs<priorEnd | e~endMs>lastEvidenceEnd then raise syntax 93.900 array('Foreign or overlapping evidence')
    priorEnd=e~endMs
    if timeMs-e~endMs<=120000 then observations~append(e)
  end
::method evidence
  expose observations
  return observations~copy
::method advance
  expose graph timeMs observations lastEvidenceEnd
  use strict arg nextMs
  if \datatype(nextMs,'W') then raise syntax 93.900 array('Time must be integer ms')
  if nextMs<timeMs then raise syntax 93.900 array('Cannot rewind immutable state')
  return .SpearTopicState~new(graph,nextMs,observations,lastEvidenceEnd)
::method observe
  expose graph timeMs observations lastEvidenceEnd
  use strict arg e
  if \e~isA(.SpearTopicEvidence) then raise syntax 93.900 array('Expected evidence object')
  if \graph~containsSense(e~sense) | e~startMs<lastEvidenceEnd then raise syntax 93.900 array('Foreign, duplicate or overlapping evidence')
  now=max(timeMs,e~endMs)
  if now-e~endMs>120000 then raise syntax 93.900 array('Evidence outside retained window')
  records=.array~new
  do old over observations
    if now-old~endMs<=120000 then records~append(old)
  end
  if records~items>=128 then records~delete(1)
  records~append(e)
  return .SpearTopicState~new(graph,now,records,e~endMs)
::method support
  expose graph timeMs observations
  use strict arg concept
  numeric digits 18
  if \graph~containsConcept(concept) then raise syntax 93.900 array('Foreign concept')
  mass=0
  do e over observations
    /* Direct evidence and one explicit graph hop. No iterative feedback,
       no double-counting the same 5ms/rolling-context observation. */
    v=e~strength*30000/(30000+timeMs-e~endMs)
    source=e~sense~concept
    if source==concept then mass+=v
    else do edge over graph~outgoing(source)
      if edge~target==concept then mass+=v*edge~weight
    end
  end
  return mass/(1+mass)

::class SpearPhoneSpan public
::attribute startMs get
::attribute endMs get
::attribute acousticDelta get
::attribute eligible get
::attribute selected get
::method init
  expose startMs endMs phones acousticDelta eligible selected
  use strict arg startMs,endMs,phoneList,acousticDelta,eligible=.true,selected=.true
  if \phoneList~isA(.array) then raise syntax 93.900 array('Phone array required')
  if phoneList~items<1 | phoneList~items>48 then raise syntax 93.900 array('Phone count bounds')
  if \datatype(startMs,'W') | \datatype(endMs,'W') then raise syntax 93.900 array('Integer ms required')
  if startMs<0 | endMs<=startMs then raise syntax 93.900 array('Invalid span')
  if \datatype(acousticDelta,'N') then raise syntax 93.900 array('Invalid acoustic cost')
  if acousticDelta<0 | acousticDelta>1e12 then raise syntax 93.900 array('Acoustic cost bounds')
  if (eligible\==.true & eligible\==.false) | (selected\==.true & selected\==.false) then raise syntax 93.900 array('Invalid path flags')
  phones=.array~new
  do p over phoneList
    if p=='' | verify(p,'ABCDEFGHIJKLMNOPQRSTUVWXYZ')>0 then raise syntax 93.900 array('Canonical phone required')
    phones~append(p)
  end
::method phones
  expose phones
  return phones~copy

::class SpearTopicCandidate public
::attribute span get
::attribute word get
::attribute sense get
::attribute predictorScore get
::attribute phonomCost get
::attribute topicBonus get
::attribute totalCost get
::method init
  expose span word sense predictorScore phonomCost topicBonus totalCost
  use strict arg span,word,sense,predictorScore,phonomCost,topicBonus
  if \span~isA(.SpearPhoneSpan) then raise syntax 93.900 array('Expected phone span')
  if word=='' | words(word)\=1 then raise syntax 93.900 array('Expected word form')
  if sense\==.nil then do
    if \sense~isA(.SpearLexicalSense) then raise syntax 93.900 array('Sense object required')
    if sense~word\==word then raise syntax 93.900 array('Sense spelling mismatch')
  end
  if \datatype(predictorScore,'N') | \datatype(phonomCost,'N') | \datatype(topicBonus,'N') then raise syntax 93.900 array('Invalid score')
  if predictorScore<0 | phonomCost<0 | topicBonus<0 then raise syntax 93.900 array('Invalid cost')
  totalCost=span~acousticDelta+phonomCost-topicBonus

::class SpearRecognitionHistory public
::attribute parent get
::attribute candidate get
::attribute state get
::attribute cost get
::method init
  expose parent candidate state cost
  use strict arg state,parent=.nil,candidate=.nil
  if \state~isA(.SpearTopicState) then raise syntax 93.900 array('Topic state object required')
  cost=0
  if parent==.nil then do
    if candidate\==.nil then raise syntax 93.900 array('Root cannot have a word')
  end
  else do
    if \parent~isA(.SpearRecognitionHistory) | \candidate~isA(.SpearTopicCandidate) then raise syntax 93.900 array('History branch objects required')
    if parent~state~graph\==state~graph | candidate~span~startMs<parent~state~timeMs | state~timeMs\=candidate~span~endMs then raise syntax 93.900 array('Graph/clock mismatch')
    if candidate~sense\==.nil then if \state~graph~containsSense(candidate~sense) then raise syntax 93.900 array('Foreign sense')
    cost=parent~cost+candidate~totalCost
  end
::method extend
  expose state
  use strict arg c,verifiedEvidence=.nil
  if \c~isA(.SpearTopicCandidate) then raise syntax 93.900 array('Candidate object required')
  next=state~advance(c~span~endMs)
  if verifiedEvidence\==.nil then do
    if \verifiedEvidence~isA(.SpearTopicEvidence) then raise syntax 93.900 array('Expected evidence object')
    if verifiedEvidence~sense\==c~sense | verifiedEvidence~startMs\=c~span~startMs | verifiedEvidence~endMs\=c~span~endMs then raise syntax 93.900 array('Evidence must match chosen branch')
    next=next~observe(verifiedEvidence)
  end
  return .SpearRecognitionHistory~new(next,self,c)
::method recentWords
  /* Objects, in chronological order. Only the legacy Phonom adapter
     may project these lexical forms to its existing string API. */
  expose parent candidate
  contextObjects=.array~new
  if parent==.nil then return contextObjects
  if parent~candidate\==.nil then contextObjects~append(parent~candidate)
  contextObjects~append(candidate)
  return contextObjects

::class SpearTopicPhonom public
::method init
  expose predictor weight cap acousticCap
  use strict arg predictor,weight=1,cap=1,acousticCap=4
  if \datatype(weight,'N') | \datatype(cap,'N') | \datatype(acousticCap,'N') then raise syntax 93.900 array('Numeric policy required')
  if weight<0 | weight>10 | cap<0 | cap>10 | acousticCap<0 | acousticCap>100 then raise syntax 93.900 array('Policy bounds')
::method rank
  expose predictor weight cap acousticCap
  use strict arg history,spans,limit=16
  numeric digits 18
  if \history~isA(.SpearRecognitionHistory) | \spans~isA(.array) then raise syntax 93.900 array('Object inputs required')
  if \datatype(limit,'W') then raise syntax 93.900 array('Limit must be whole')
  if limit<1 | limit>100 | spans~items<1 | spans~items>32 then raise syntax 93.900 array('Rank bounds')
  first=spans[1]
  if \first~isA(.SpearPhoneSpan) then raise syntax 93.900 array('Expected span')
  if first~startMs<history~state~timeMs then raise syntax 93.900 array('Span precedes history')
  selected=.nil
  do s over spans
    if \s~isA(.SpearPhoneSpan) then raise syntax 93.900 array('Expected span')
    if s~startMs\=first~startMs | s~endMs\=first~endMs then raise syntax 93.900 array('Spans must share interval')
    if s~selected then do
      if selected\==.nil then raise syntax 93.900 array('Multiple selected paths')
      selected=s
    end
  end
  if selected==.nil then raise syntax 93.900 array('Selected path required')
  /* Existing Phonom dev2 accepts strings: projection only at that
     boundary, never the concept, evidence, sense or branch representation. */
  forms=.array~new
  do w over history~recentWords
    forms~append(w~word)
  end
  if forms~items=0 then ctx=''
  else ctx=forms~toString('L',' ')
  state=history~state~advance(first~startMs)
  graph=state~graph
  groups=.array~new; bestScore=0
  do s over spans
    if s\==selected then do
      if \s~eligible | \selected~eligible | s~acousticDelta>selected~acousticDelta+acousticCap then iterate
    end
    options=predictor~predict(ctx,s~phones~toString('L',' '),'',limit,'COMPLETE')
    do o over options
      bestScore=max(bestScore,o['SCORE'])
    end
    groups~append(.array~of(s,options))
  end
  ranked=.array~new
  do group over groups
    s=group[1]; options=group[2]
    if options~items=0 then do
      ranked~append(.SpearTopicCandidate~new(s,'<unk>',.nil,0,weight,0))
      iterate
    end
    do o over options
      form=o['WORD']; score=o['SCORE']; lexical=0
      if bestScore>0 then lexical=weight*(1-score/bestScore)
      senses=graph~sensesFor(form)
      if senses~items=0 then ranked~append(.SpearTopicCandidate~new(s,form,.nil,score,lexical,0))
      else do sense over senses
        bonus=cap*state~support(sense~concept)
        ranked~append(.SpearTopicCandidate~new(s,form,sense,score,lexical,bonus))
      end
    end
  end
  /* Topic can rerank supplied acoustic/lexical candidates, not fabricate
     phones or a word. Return every sense for each retained word. */
  return ranked~stableSortWith(.SpearTopicComparator~new)

::method forecast
  /* Prefix forecasts are a DIFFERENT type from observed word candidates.
     They contain no acoustic span, cannot extend a recognition history
     and cannot update topic evidence. */
  expose predictor weight cap
  use strict arg history,prefix,limit=32
  numeric digits 18
  if \history~isA(.SpearRecognitionHistory) | \prefix~isA(.array) then raise syntax 93.900 array('Forecast object inputs required')
  if \datatype(limit,'W') then raise syntax 93.900 array('Limit must be whole')
  if limit<1 | limit>100 | prefix~items>48 then raise syntax 93.900 array('Forecast bounds')
  forms=.array~new
  do previous over history~recentWords
    forms~append(previous~word)
  end
  ctx=''
  if forms~items>0 then ctx=forms~toString('L',' ')
  phones=''
  if prefix~items>0 then phones=prefix~toString('L',' ')
  do slot over prefix
    if slot=='' | verify(slot,'ABCDEFGHIJKLMNOPQRSTUVWXYZ')>0 then raise syntax 93.900 array('Expected canonical phone')
  end
  options=predictor~predict(ctx,phones,'',limit,'PREFIX')
  ranked=.array~new
  if options~items=0 then return ranked
  maxScore=options[1]['SCORE']
  do o over options
    wordForm=o['WORD']; score=o['SCORE']; lexical=0
    if maxScore>0 then lexical=weight*(1-score/maxScore)
    pronunciation=o['PHONES']~makeArray(' ')
    senses=history~state~graph~sensesFor(wordForm)
    if senses~items=0 then ranked~append(.SpearTopicForecast~new(wordForm,.nil,pronunciation,prefix~items,score,lexical,0))
    else do sense over senses
      bonus=cap*history~state~support(sense~concept)
      ranked~append(.SpearTopicForecast~new(wordForm,sense,pronunciation,prefix~items,score,lexical,bonus))
    end
  end
  return ranked~stableSortWith(.SpearTopicComparator~new)

::class SpearTopicForecast public
::attribute word get
::attribute sense get
::attribute prefixLength get
::attribute predictorScore get
::attribute phonomCost get
::attribute topicBonus get
::attribute totalCost get
::method init
  expose word sense phones prefixLength predictorScore phonomCost topicBonus totalCost
  use strict arg word,sense,pronunciation,prefixLength,predictorScore,phonomCost,topicBonus
  if \pronunciation~isA(.array) then raise syntax 93.900 array('Pronunciation array required')
  if \datatype(prefixLength,'W') then raise syntax 93.900 array('Prefix length required')
  if prefixLength<0 | prefixLength>pronunciation~items then raise syntax 93.900 array('Invalid prefix length')
  if sense\==.nil then do
    if \sense~isA(.SpearLexicalSense) then raise syntax 93.900 array('Sense object required')
    if sense~word\==word then raise syntax 93.900 array('Sense spelling mismatch')
  end
  if \datatype(predictorScore,'N') | \datatype(phonomCost,'N') | \datatype(topicBonus,'N') then raise syntax 93.900 array('Invalid score')
  if predictorScore<0 | phonomCost<0 | topicBonus<0 then raise syntax 93.900 array('Invalid score bounds')
  phones=pronunciation~copy
  totalCost=phonomCost-topicBonus
::method phones
  expose phones
  return phones~copy
::method nextPhone
  expose phones prefixLength
  if prefixLength=phones~items then return .nil
  return phones[prefixLength+1]

::class SpearTopicComparator public
::method compare
  use strict arg a,b
  if a~totalCost<b~totalCost then return -1
  if a~totalCost>b~totalCost then return 1
  return 0
