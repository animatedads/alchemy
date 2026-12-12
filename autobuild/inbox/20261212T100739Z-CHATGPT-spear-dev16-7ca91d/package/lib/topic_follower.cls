/* SPEAR dev15. Direct integration with released Topic Follower dev3.
   No replacement graph, sense identifiers or text prompts. */
::class SpearFollowerEvidence public
::attribute object get
::attribute startMs get
::attribute endMs get
::attribute provenance get
::method init
  expose object startMs endMs provenance
  use strict arg object,startMs,endMs,provenance
  if \object~isA(.LexicalForm) & \object~hasMethod('ID') then raise syntax 93.900 array('Native lexical or concept object required')
  if \datatype(startMs,'W') | \datatype(endMs,'W') then raise syntax 93.900 array('Integer ms required')
  if startMs<0 | endMs<=startMs then raise syntax 93.900 array('Invalid evidence interval')
  if provenance\=='VERIFIED-LEXICAL' & provenance\=='EXTERNAL-CONFIRMATION' then raise syntax 93.900 array('Speculative evidence prohibited')
  if \object~isA(.LexicalForm) & provenance\=='EXTERNAL-CONFIRMATION' then raise syntax 93.900 array('Audio does not independently establish a homophonous concept')

::class SpearFollowerState public
::attribute model get
::attribute timeMs get
::attribute lastEvidenceEnd get
::method init
  expose model timeMs lastEvidenceEnd records
  use strict arg model,timeMs=0,inputRecords=(.array~new),lastEvidenceEnd=0
  if \model~isA(.TopicModel) | \inputRecords~isA(.array) then raise syntax 93.900 array('Native topic model and evidence arrays required')
  if \datatype(timeMs,'W') | \datatype(lastEvidenceEnd,'W') then raise syntax 93.900 array('Integer clocks required')
  if timeMs<0 | lastEvidenceEnd<0 | lastEvidenceEnd>timeMs | inputRecords~items>128 then raise syntax 93.900 array('State bounds')
  records=.array~new
  priorEnd=0
  do e over inputRecords
    self~validate(e)
    if e~startMs<priorEnd | e~endMs>lastEvidenceEnd then raise syntax 93.900 array('Evidence out of order')
    priorEnd=e~endMs
    if timeMs-e~endMs<=120000 then records~append(e)
  end
::method validate private
  expose model
  use strict arg e
  if \e~isA(.SpearFollowerEvidence) then raise syntax 93.900 array('Native evidence record required')
  obj=e~object
  if \obj~isA(.LexicalForm) then do
    if \model~ownsConcept(obj) then raise syntax 93.900 array('Foreign concept identity')
  end
  else do
    if obj~language\=='en-GB' then raise syntax 93.900 array('Unsupported semantic language')
    key=obj~language'|'obj~text
    if model~forms~hasIndex(key) then do
      if model~forms[key]\==obj then raise syntax 93.900 array('Foreign lexical identity')
    end
    else if obj~concepts~items>0 then raise syntax 93.900 array('Unknown lexical form may not supply fake graph links')
  end
::method evidence
  expose records
  return records~copy
::method advance
  expose model timeMs records lastEvidenceEnd
  use strict arg nextMs
  if \datatype(nextMs,'W') then raise syntax 93.900 array('Integer clock required')
  if nextMs<timeMs then raise syntax 93.900 array('Cannot rewind state')
  return .SpearFollowerState~new(model,nextMs,records,lastEvidenceEnd)
::method observe
  expose model timeMs lastEvidenceEnd records
  use strict arg e
  self~validate(e)
  if e~startMs<lastEvidenceEnd then raise syntax 93.900 array('Duplicate or overlapping evidence')
  nextMs=max(timeMs,e~endMs)
  if nextMs-e~endMs>120000 then raise syntax 93.900 array('Expired evidence')
  kept=.array~new
  do rec over records
    if nextMs-rec~endMs<=120000 then kept~append(rec)
  end
  if kept~items>=128 then kept~delete(1)
  kept~append(e)
  return .SpearFollowerState~new(model,nextMs,kept,e~endMs)
::method session
  /* TopicSession is mutable; replay is used rather than a deep fork. Replay
     bounded confirmed object evidence to make an isolated session; all
     sessions share the same trusted read-only native TopicModel graph. */
  expose model records
  isolated=model~session
  do rec over records
    if rec~object~isA(.LexicalForm) then isolated~observeForm(rec~object)
    else isolated~observeConcept(rec~object)
  end
  return isolated

::class SpearFollowerWord public
::attribute span get
::attribute phonomScore get
::attribute phonomCost get
::attribute topicProbability get
::attribute topicBonus get
::attribute totalCost get
::method init
  expose span form senses phonomScore phonomCost topicProbability topicBonus totalCost
  use strict arg span,hyp,phonomScore,phonomCost,topicBonus
  if \span~isA(.SpearPhoneSpan) | \hyp~isA(.WordHypothesis) then raise syntax 93.900 array('Expected span and native word hypothesis')
  if \datatype(phonomScore,'N') | \datatype(phonomCost,'N') | \datatype(topicBonus,'N') then raise syntax 93.900 array('Invalid rank score')
  form=hyp~form; senses=hyp~senses~copy; topicProbability=hyp~probability
  totalCost=span~acousticDelta+phonomCost-topicBonus
::method form
  expose form
  return form
::method string
  expose form
  return form~string
::method word
  return self~string
::method senses
  expose senses
  return senses~copy
::method concept
  expose senses
  if senses~items=0 then return .nil
  if senses[1]~probability<=.5 then return .nil
  return senses[1]~concept
::method observation
  expose form senses
  use strict arg used=.false
  /* Native observation, all alternatives, no invented evidence. */
  return .TokenObservation~new(form,senses~copy,used,form~string)

::class SpearFollowerForecast public
::attribute phonomScore get
::attribute phonomCost get
::attribute topicProbability get
::attribute topicBonus get
::attribute totalCost get
::method init
  expose form senses phones prefixLength phonomScore phonomCost topicProbability topicBonus totalCost
  use strict arg hyp,pronunciation,prefixLength,phonomScore,phonomCost,topicBonus
  if \hyp~isA(.WordHypothesis) | \pronunciation~isA(.array) then raise syntax 93.900 array('Native word hypothesis and phone array required')
  if \datatype(prefixLength,'W') then raise syntax 93.900 array('Prefix length required')
  if prefixLength<0 | prefixLength>pronunciation~items then raise syntax 93.900 array('Invalid prefix length')
  form=hyp~form; senses=hyp~senses~copy; phones=pronunciation~copy; topicProbability=hyp~probability
  totalCost=phonomCost-topicBonus
::method form
  expose form
  return form
::method string
  expose form
  return form~string
::method word
  return self~string
::method senses
  expose senses
  return senses~copy
::method concept
  expose senses
  if senses~items=0 then return .nil
  if senses[1]~probability<=.5 then return .nil
  return senses[1]~concept
::method phones
  expose phones
  return phones~copy
::method nextPhone
  expose phones prefixLength
  if prefixLength=phones~items then return .nil
  return phones[prefixLength+1]

::class SpearFollowerHistory public
::attribute parent get
::attribute candidate get
::attribute state get
::attribute cost get
::attribute verified get
::attribute usedAsEvidence get
::method init
  expose parent candidate state cost verified usedAsEvidence
  use strict arg state,parent=.nil,candidate=.nil,verified=.false,usedAsEvidence=.false
  if \state~isA(.SpearFollowerState) then raise syntax 93.900 array('Native topic state required')
  cost=0
  if parent==.nil then do
    if candidate\==.nil | verified | usedAsEvidence then raise syntax 93.900 array('Root cannot have a word')
  end
  else do
    if \parent~isA(.SpearFollowerHistory) | \candidate~isA(.SpearFollowerWord) then raise syntax 93.900 array('Observed word branch required')
    if parent~state~model\==state~model | candidate~span~startMs<parent~state~timeMs | candidate~span~endMs\=state~timeMs then raise syntax 93.900 array('Graph/clock mismatch')
    key=candidate~form~language'|'candidate~form~text
    if state~model~forms~hasIndex(key) then do
      if state~model~forms[key]\==candidate~form then raise syntax 93.900 array('Foreign word identity')
    end
    else if candidate~form~concepts~items>0 then raise syntax 93.900 array('Foreign word senses')
    cost=parent~cost+candidate~totalCost
  end
::method extend
  expose state
  use strict arg c,e=.nil
  if \c~isA(.SpearFollowerWord) then raise syntax 93.900 array('Only observed acoustic word candidate may extend history')
  next=state~advance(c~span~endMs)
  verified=.false; used=.false
  if e\==.nil then do
    if \e~isA(.SpearFollowerEvidence) then raise syntax 93.900 array('Evidence object required')
    /* Independently confirmed word, not a chosen meaning. Explicit concept
       evidence has separate state API, not a second vote for the same audio. */
    if e~object\==c~form | e~startMs\=c~span~startMs | e~endMs\=c~span~endMs then raise syntax 93.900 array('Evidence must match acoustic word')
    /* Preserve the actual provider's evidence decision for this
       confirmed word, using its pre-token context. */
    snapshot=state~advance(c~span~startMs)~session~observeForm(e~object)
    used=snapshot~usedAsEvidence
    next=next~observe(e)
    verified=.true
  end
  return .SpearFollowerHistory~new(next,self,c,verified,used)
::method recentWords
  expose parent candidate
  answer=.array~new
  if parent==.nil then return answer
  if parent~candidate\==.nil then answer~append(parent~candidate)
  answer~append(candidate)
  return answer
::method sentence
  /* Native TopicSentence< TokenObservation >, not text. Unknown and
     ambiguous words preserve their positions and .nil concepts. */
  answer=.TopicSentence~new
  reverseWords=.array~new
  cursor=self
  do while cursor~parent\==.nil
    reverseWords~append(cursor~candidate~observation(cursor~usedAsEvidence))
    cursor=cursor~parent
  end
  do i=reverseWords~items to 1 by -1
    answer~append(reverseWords[i])
  end
  return answer

::class SpearFollowerPhonom public
::method init
  expose predictor weight cap acousticCap
  use strict arg predictor,weight=.5,cap=1,acousticCap=4
  if \datatype(weight,'N') | \datatype(cap,'N') | \datatype(acousticCap,'N') then raise syntax 93.900 array('Numeric policy required')
  if weight<0 | weight>10 | cap<0 | cap>10 | acousticCap<0 | acousticCap>100 then raise syntax 93.900 array('Policy bounds')
::method context private
  use strict arg history
  forms=.array~new
  do c over history~recentWords
    forms~append(c~word)
  end
  if forms~items=0 then return ''
  return forms~toString('L',' ')
::method topicHypotheses private
  use strict arg state,forms
  /* Native Topic Follower receives actual LexicalForm objects. It is
     called without Phonom priors to retain separate score provenance. */
  session=state~session
  neutral=state~model~session
  hypotheses=.table~new; gains=.table~new
  do h over session~predict(forms,forms~items)
    form=h~form
    hypotheses[form~text]=h
    activeScore=session~wordScore(form~text)
    neutralScore=neutral~wordScore(form~text)
    if state~model~background~hasIndex(form~text) & activeScore+neutralScore>0 then gains[form~text]=(activeScore-neutralScore)/(activeScore+neutralScore)
    else gains[form~text]=0
  end
  return .array~of(hypotheses,gains)
::method britishOptions private
  expose predictor cap
  use strict arg bridge,context,phones,limit,mode
  opts=.array~new
  /* A zero cap must disable topic selection before top-K truncation.
     Older Phonom providers retain a neutral raw shortlist with native senses. */
  if cap=0 then do
    if bridge~hasMethod('PREDICTNEUTRAL') then candidates=bridge~predictNeutral(context,phones,'',limit,mode)
    else do
      do row over predictor~predict(context,phones,'',limit,mode)
        hs=bridge~session~predict(.array~of(row['WORD']),1)
        if hs~items\=1 then raise syntax 93.900 array('Topic provider omitted neutral candidate')
        row['HYPOTHESIS']=hs[1]
        row['GAIN']=0
        opts~append(row)
      end
      return opts
    end
  end
  else candidates=bridge~predict(context,phones,'',limit,mode)
  do c over candidates
    row=.directory~new
    row['WORD']=c~form~text; row['PHONES']=c~phones
    row['SCORE']=c~baseScore; row['HYPOTHESIS']=c~hypothesis
    row['GAIN']=(c~topicFactor-1)/(c~topicFactor+1)
    opts~append(row)
  end
  return opts
::method rank
  expose predictor weight cap acousticCap
  use strict arg history,spans,limit=32
  numeric digits 18
  if \history~isA(.SpearFollowerHistory) | \spans~isA(.array) then raise syntax 93.900 array('Object inputs required')
  if \datatype(limit,'W') then raise syntax 93.900 array('Whole limit required')
  if limit<1 | limit>100 | spans~items<1 | spans~items>32 then raise syntax 93.900 array('Rank bounds')
  first=spans[1]
  if \first~isA(.SpearPhoneSpan) then raise syntax 93.900 array('Expected span')
  if first~startMs<history~state~timeMs then raise syntax 93.900 array('Span precedes history')
  selected=.nil
  do s over spans
    if \s~isA(.SpearPhoneSpan) then raise syntax 93.900 array('Expected span')
    if s~startMs\=first~startMs | s~endMs\=first~endMs then raise syntax 93.900 array('Mixed span bounds')
    if s~selected then do
      if selected\==.nil then raise syntax 93.900 array('Multiple selected paths')
      selected=s
    end
  end
  if selected==.nil then raise syntax 93.900 array('Selected path required')
  state=history~state~advance(first~startMs)
  model=state~model; context=self~context(history)
  groups=.array~new; forms=.array~new; bestScore=0
  gb=(predictor~profileId=='en-GB-RP')
  if gb then bridge=.PhonomTopicPredictor~new(predictor,state~session)
  do s over spans
    if s\==selected then do
      if \s~eligible | \selected~eligible | s~acousticDelta>selected~acousticDelta+acousticCap then iterate
    end
    if gb then options=self~britishOptions(bridge,context,s~phones~toString('L',' '),limit,'COMPLETE')
    else options=predictor~predict(context,s~phones~toString('L',' '),'',limit,'COMPLETE')
    do o over options
      forms~append(model~form(o['WORD']))
      bestScore=max(bestScore,o['SCORE'])
    end
    groups~append(.array~of(s,options))
  end
  if \gb then predictions=self~topicHypotheses(state,forms)
  ranked=.array~new
  do group over groups
    s=group[1]; options=group[2]
    if options~items=0 then do
      unknown=.WordHypothesis~new(model~form('<unk>'),0,.array~new)
      ranked~append(.SpearFollowerWord~new(s,unknown,0,weight,0))
      iterate
    end
    do o over options
      form=o['WORD']; score=o['SCORE']; lexical=0
      if bestScore>0 then lexical=weight*(1-score/bestScore)
      if gb then do
        hyp=o['HYPOTHESIS']; bonus=cap*o['GAIN']
      end
      else do
        hyp=predictions[1][form]
        if hyp==.nil then raise syntax 93.900 array('Topic model omitted lexical form')
        bonus=cap*predictions[2][form]
      end
      ranked~append(.SpearFollowerWord~new(s,hyp,score,lexical,bonus))
    end
  end
  return ranked~stableSortWith(.SpearTopicComparator~new)
::method forecast
  expose predictor weight cap
  use strict arg history,prefix,limit=32
  numeric digits 18
  if \history~isA(.SpearFollowerHistory) | \prefix~isA(.array) then raise syntax 93.900 array('Forecast object inputs required')
  if \datatype(limit,'W') then raise syntax 93.900 array('Whole limit required')
  if limit<1 | limit>100 | prefix~items>48 then raise syntax 93.900 array('Forecast bounds')
  do ph over prefix
    if ph=='' | verify(ph,'ABCDEFGHIJKLMNOPQRSTUVWXYZ')>0 then raise syntax 93.900 array('Expected canonical phone')
  end
  evidence=''
  if prefix~items>0 then evidence=prefix~toString('L',' ')
  gb=(predictor~profileId=='en-GB-RP')
  if gb then do
    bridge=.PhonomTopicPredictor~new(predictor,history~state~session)
    options=self~britishOptions(bridge,self~context(history),evidence,limit,'PREFIX')
  end
  else options=predictor~predict(self~context(history),evidence,'',limit,'PREFIX')
  ranked=.array~new
  if options~items=0 then return ranked
  forms=.array~new
  do o over options
    forms~append(history~state~model~form(o['WORD']))
  end
  if \gb then predictions=self~topicHypotheses(history~state,forms)
  bestScore=0
  do o over options
    bestScore=max(bestScore,o['SCORE'])
  end
  do o over options
    form=o['WORD']; score=o['SCORE']; lexical=0
    if bestScore>0 then lexical=weight*(1-score/bestScore)
    if gb then do
      hyp=o['HYPOTHESIS']; bonus=cap*o['GAIN']
    end
    else do
      hyp=predictions[1][form]
      if hyp==.nil then raise syntax 93.900 array('Topic model omitted lexical form')
      bonus=cap*predictions[2][form]
    end
    ranked~append(.SpearFollowerForecast~new(hyp,o['PHONES']~makeArray(' '),prefix~items,score,lexical,bonus))
  end
  return ranked~stableSortWith(.SpearTopicComparator~new)

::requires 'lib/topic.cls'
::requires 'TopicFollower.cls'
::requires 'PhonomTopicPredictor.cls'
