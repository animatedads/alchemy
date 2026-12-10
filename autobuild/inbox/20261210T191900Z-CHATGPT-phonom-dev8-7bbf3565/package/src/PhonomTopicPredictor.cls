/* Optional bridge: real Topic Follower objects stay attached to predictions.
   No topic inference or acoustic modelling is duplicated here. */
/* Policy is a pure function of the current confirmed posterior. It does
   not learn from searches or depend on how often a UI calls predict. */
::class PhonomTopicLockPolicy public
::attribute minimumEvidence get
::attribute minimumProbability get
::attribute minimumMargin get
::method init
  expose minimumEvidence minimumProbability minimumMargin
  use strict arg minimumEvidence=3,minimumProbability=.75,minimumMargin=.25
  numeric digits 18
  if \datatype(minimumEvidence,'W') | \datatype(minimumProbability,'N') | \datatype(minimumMargin,'N') then
    raise syntax 93.900 array('Invalid topic lock policy')
  if minimumEvidence < 1 | minimumProbability <= .5 | minimumProbability > 1 | minimumMargin < 0 | minimumMargin > 1 then
    raise syntax 93.900 array('Invalid topic lock threshold')

::method assess
  expose minimumEvidence minimumProbability minimumMargin
  use strict arg session
  numeric digits 18
  ranking = session~rank('subject')
  count = session~axisEvidence['subject']
  leader = ranking[1]~node
  probability = ranking[1]~probability
  second = 0
  if ranking~items > 1 then second = ranking[2]~probability
  margin = probability - second
  state = 'UNLOCKED'
  node = .nil
  if count >= minimumEvidence & probability >= minimumProbability & margin >= minimumMargin then do
    state = 'LOCKED'
    node = leader
  end
  return .PhonomTopicLock~new(state,node,leader,probability,margin,count)

::class PhonomTopicLock public
::attribute state get
::attribute node get
::attribute leader get
::attribute probability get
::attribute margin get
::attribute evidence get
::method init
  expose state node leader probability margin evidence
  use strict arg state,node,leader,probability,margin,evidence
::method locked
  expose state
  return state == 'LOCKED'
::method string
  expose state node
  if node == .nil then return state
  return state node~id

::class PhonomTopicCandidate public
::attribute hypothesis get
::attribute baseScore get
::attribute topicFactor get
::attribute score get
::attribute phones get
::attribute t9 get
::attribute session get
::attribute topicLock get
::attribute acousticFactor get

::method init
  expose hypothesis baseScore topicFactor score phones t9 session topicLock acousticFactor
  use strict arg hypothesis, baseScore, topicFactor, score, phones, t9, session, topicLock=.nil, acousticFactor=1

::method form
  expose hypothesis
  return hypothesis~form
::method concept
  expose hypothesis
  return hypothesis~concept
::method senses
  expose hypothesis
  return hypothesis~senses
::method probability
  expose hypothesis
  return hypothesis~probability
::method string
  expose hypothesis
  return hypothesis~string

::class PhonomTopicPredictor public
::attribute predictor get
::attribute session get
::attribute lockPolicy get

::method init
  expose predictor session neutral known neutralWeights cacheRevision factorCache allFactors lockPolicy lockSnapshot
  use strict arg predictor,session,lockPolicy=.nil
  if predictor~profileId \== 'en-GB-RP' then raise syntax 93.900 array('Topic-aware Phonom requires en-GB-RP')
  if \session~isA(.TopicSession) then raise syntax 93.900 array('Expected TopicSession')
  if lockPolicy == .nil then lockPolicy = .PhonomTopicLockPolicy~new
  if \lockPolicy~isA(.PhonomTopicLockPolicy) then raise syntax 93.900 array('Expected PhonomTopicLockPolicy')
  lockSnapshot = .nil
  neutral = session~model~session
  /* Lexical topics, including graph-imported zero-count forms, are in the
     TopicModel background. Unknown words must remain neutral, not disappear. */
  known = session~model~background
  neutralWeights = .table~new
  cacheRevision = -1
  factorCache = .table~new
  allFactors = .nil

::method refresh private
  expose session cacheRevision factorCache allFactors lockPolicy lockSnapshot
  /* TopicSession evidence changes iff scores change. Unknown/stopword
     observations do not alter the posterior. The caller owns the session. */
  if cacheRevision = session~evidence then return
  cacheRevision = session~evidence
  lockSnapshot = lockPolicy~assess(session)
  factorCache = .table~new
  allFactors = .nil

::method topicLock
  expose lockSnapshot
  self~refresh
  return lockSnapshot

::method factor private
  expose session neutral known neutralWeights factorCache lockSnapshot
  use strict arg wordText
  numeric digits 18
  if \lockSnapshot~locked then return 1
  if \known~hasIndex(wordText) then return 1
  if factorCache~hasIndex(wordText) then return factorCache[wordText]
  if \neutralWeights~hasIndex(wordText) then neutralWeights[wordText] = neutral~wordScore(wordText)
  baseline = neutralWeights[wordText]
  if baseline <= 0 then return 1
  /* Topic-only relative likelihood: avoid multiplying two lexical frequency
     priors. Bound the influence; never make a topic a hard constraint. */
  multiplier = max(0.125,min(8,session~wordScore(wordText)/baseline))
  factorCache[wordText] = multiplier
  return multiplier

::method completeFactors private
  expose predictor session known allFactors lockSnapshot
  if allFactors \== .nil then return allFactors
  allFactors = .table~new
  if \lockSnapshot~locked then return allFactors
  do w over known~allIndexes
    if \predictor~hasWord(w) then iterate
    f = self~factor(w)
    if f \= 1 then allFactors[w] = f
  end
  return allFactors

::method predict
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.true)

::method predictAllophones
  expose predictor
  use strict arg history='',evidence='',keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  return self~predict(history,predictor~allophonesToPhonemes(evidence,profile),keys,limit,phoneMode,keyMode)


::method predictWeightedAllophones
  use strict arg history,slots,keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  if slots == .nil then raise syntax 93.900 array('Expected evidence Array')
  return self~rank(history,'',keys,limit,phoneMode,keyMode,.false,slots,profile)

::method predictNeutral
  /* Disable lexical topic weighting BEFORE shortlist selection. Preserve
     the caller's native session, lock snapshot and sense annotations. */
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.true,.nil,.nil,.false)

::method predictAllophonesNeutral
  expose predictor
  use strict arg history='',evidence='',keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  return self~predictNeutral(history,predictor~allophonesToPhonemes(evidence,profile),keys,limit,phoneMode,keyMode)

::method predictWeightedAllophonesNeutral
  use strict arg history,slots,keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  if slots == .nil then raise syntax 93.900 array('Expected evidence Array')
  return self~rank(history,'',keys,limit,phoneMode,keyMode,.false,slots,profile,.false)

::method predictExhaustive
  /* Dev3 scan retained as a reference path, including complete normalisation. */
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.false)

::method rank private
  expose predictor session
  use strict arg history,evidence,keys,limit,phoneMode,keyMode,fast,slots=.nil,profile=.nil,useTopic=.true
  numeric digits 18
  if \datatype(limit,'W') then raise syntax 93.900 array('limit must be an integer')
  if limit < 1 | limit > 100 then raise syntax 93.900 array('limit must be 1..100')
  phoneMode = phoneMode~upper
  keyMode = keyMode~upper
  if (phoneMode \== 'PREFIX' & phoneMode \== 'COMPLETE') | (keyMode \== 'PREFIX' & keyMode \== 'COMPLETE') then
    raise syntax 93.900 array ('mode must be PREFIX or COMPLETE')
  self~refresh
  if fast & evidence~space == '' & keys~strip == '' then do
    factors = .table~new
    if useTopic then factors = self~completeFactors
    ranked = predictor~nextWithFactors(history,factors,limit)
    return self~makeAnswer(ranked[1],ranked[2])
  end
  if slots == .nil then candidates = predictor~compatibleCandidates(history,evidence,keys,phoneMode,keyMode)
  else candidates = predictor~compatibleWeightedCandidates(history,slots,keys,phoneMode,keyMode,profile)
  best = .array~new
  total = 0
  do candidate over candidates
    w = candidate['WORD']
    topic = 1
    if useTopic then topic = self~factor(w)
    combined = candidate['SCORE'] * topic
    total += combined
    if best~items = limit then do
      worst = best[limit]
      if combined < worst[2] | (combined = worst[2] & w >> worst[1]['WORD']) then iterate
    end
    at = best~items + 1
    do i = 1 to best~items
      old = best[i]
      if combined > old[2] | (combined = old[2] & w << old[1]['WORD']) then do
        at = i
        leave
      end
    end
    if at > limit then iterate
    do i = min(limit,best~items+1) to at+1 by -1
      best[i] = best[i-1]
    end
    best[at] = .array~of(candidate,combined,topic)
  end
  return self~makeAnswer(best,total)

::method makeAnswer private
  expose session lockSnapshot
  use strict arg best,total
  numeric digits 18
  answer = .array~new
  if total <= 0 then return answer
  /* The denominator includes ALL compatible candidates, not only top K.
     WordHypothesis is Topic Follower's actual public object class. */
  do pick over best
    row = pick[1]
    w = row['WORD']
    form = session~model~form(w)
    senses = session~senses(w)
    hypothesis = .WordHypothesis~new(form,pick[2]/total,senses)
    base = row['SCORE']
    acoustic = 1
    if row~hasIndex('BASE_SCORE') then base = row['BASE_SCORE']
    if row~hasIndex('ACOUSTIC_FACTOR') then acoustic = row['ACOUSTIC_FACTOR']
    answer~append(.PhonomTopicCandidate~new(hypothesis,base,pick[3],pick[2],row['PHONES'],row['T9'],session,lockSnapshot,acoustic))
  end
  return answer

::method accept
  expose session
  use strict arg candidate,surface=.nil,offset=.nil
  if \candidate~isA(.PhonomTopicCandidate) then raise syntax 93.900 array('Expected PhonomTopicCandidate')
  if candidate~session \== session then raise syntax 93.900 array('Candidate belongs to a different topic session')
  /* Confirmed observations only: predictions themselves never self-train. */
  return session~observeForm(candidate~form,surface,offset)

::requires 'PhonomPredictor.cls'
::requires 'TopicFollower.cls'
