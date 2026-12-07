/* Optional bridge: real Topic Follower objects stay attached to predictions.
   No topic inference or acoustic modelling is duplicated here. */
::class PhonomTopicCandidate public
::attribute hypothesis get
::attribute baseScore get
::attribute topicFactor get
::attribute score get
::attribute phones get
::attribute t9 get
::attribute session get

::method init
  expose hypothesis baseScore topicFactor score phones t9 session
  use strict arg hypothesis, baseScore, topicFactor, score, phones, t9, session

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

::method init
  expose predictor session neutral known neutralWeights cacheRevision factorCache allFactors
  use strict arg predictor,session
  if predictor~profileId \== 'en-GB-RP' then raise syntax 93.900 array('Topic Follower dev1 requires en-GB-RP')
  if \session~isA(.TopicSession) then raise syntax 93.900 array('Expected TopicSession')
  neutral = session~model~session
  /* Lexical topics, including graph-imported zero-count forms, are in the
     TopicModel background. Unknown words must remain neutral, not disappear. */
  known = session~model~background
  neutralWeights = .table~new
  cacheRevision = -1
  factorCache = .table~new
  allFactors = .nil

::method refresh private
  expose session cacheRevision factorCache allFactors
  /* TopicSession evidence changes iff scores change. Unknown/stopword
     observations do not alter the posterior. The caller owns the session. */
  if cacheRevision = session~evidence then return
  cacheRevision = session~evidence
  factorCache = .table~new
  allFactors = .nil

::method factor private
  expose session neutral known neutralWeights factorCache
  use strict arg wordText
  numeric digits 18
  if session~evidence = 0 then return 1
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
  expose predictor session known allFactors
  if allFactors \== .nil then return allFactors
  allFactors = .table~new
  if session~evidence = 0 then return allFactors
  do w over known~allIndexes
    if \predictor~hasWord(w) then iterate
    f = self~factor(w)
    if f \= 1 then allFactors[w] = f
  end
  return allFactors

::method predict
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.true)

::method predictExhaustive
  /* Dev3 scan retained as a reference path, including complete normalisation. */
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.false)

::method rank private
  expose predictor session
  use strict arg history,evidence,keys,limit,phoneMode,keyMode,fast
  numeric digits 18
  if \datatype(limit,'W') then raise syntax 93.900 array('limit must be an integer')
  if limit < 1 | limit > 100 then raise syntax 93.900 array('limit must be 1..100')
  phoneMode = phoneMode~upper
  keyMode = keyMode~upper
  if (phoneMode \== 'PREFIX' & phoneMode \== 'COMPLETE') | (keyMode \== 'PREFIX' & keyMode \== 'COMPLETE') then
    raise syntax 93.900 array ('mode must be PREFIX or COMPLETE')
  self~refresh
  if fast & evidence~space == '' & keys~strip == '' then do
    ranked = predictor~nextWithFactors(history,self~completeFactors,limit)
    return self~makeAnswer(ranked[1],ranked[2])
  end
  candidates = predictor~compatibleCandidates(history,evidence,keys,phoneMode,keyMode)
  best = .array~new
  total = 0
  do candidate over candidates
    w = candidate['WORD']
    topic = self~factor(w)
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
  expose session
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
    answer~append(.PhonomTopicCandidate~new(hypothesis,row['SCORE'],pick[3],pick[2],row['PHONES'],row['T9'],session))
  end
  return answer

::method accept
  expose session
  use strict arg candidate,surface=.nil
  if \candidate~isA(.PhonomTopicCandidate) then raise syntax 93.900 array('Expected PhonomTopicCandidate')
  if candidate~session \== session then raise syntax 93.900 array('Candidate belongs to a different topic session')
  /* Confirmed observations only: predictions themselves never self-train. */
  return session~observeForm(candidate~form,surface)

::requires 'PhonomPredictor.cls'
::requires 'TopicFollower.cls'
