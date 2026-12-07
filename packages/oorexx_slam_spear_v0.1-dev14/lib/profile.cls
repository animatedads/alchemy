/* Private SPEAR routing. "Profile" is an acoustic expert key, not identity.
   No speaker names, labels, captions, paths, or test truth enter scoring. */
::class SpearRoutePolicy public
::attribute minFrames get
::attribute sampleFrames get
::attribute minPhoneFrames get
::attribute minGain get
::attribute minMargin get
::attribute maxCost get
::method init
  expose minFrames sampleFrames minPhoneFrames minGain minMargin maxCost
  use strict arg minFrames,sampleFrames,minPhoneFrames,minGain,minMargin,maxCost
  do n over .array~of(minFrames,sampleFrames,minPhoneFrames)
    if \datatype(n,'W') | n<1 then raise syntax 93.900 array('Expected positive whole routing bounds')
  end
  if sampleFrames>256 | minFrames>sampleFrames then raise syntax 93.900 array('Invalid frame bounds')
  do v over .array~of(minGain,minMargin,maxCost)
    if \datatype(v,'N') | abs(v)>1E9 then raise syntax 93.900 array('Invalid routing threshold')
  end
  if minGain<=0 | minMargin<=0 then raise syntax 93.900 array('Require positive gain and margin')
::method snapshot
  return .SpearRoutePolicy~new(self~minFrames,self~sampleFrames,self~minPhoneFrames,self~minGain,self~minMargin,self~maxCost)

::method save
  use strict arg path
  f=.stream~new(path)
  if f~open('WRITE REPLACE')\=='READY:' then raise syntax 93.900 array('Cannot write routing policy')
  f~lineout('schema'||'09'x||'min_frames'||'09'x||'sample_frames'||'09'x||'min_phone_frames'||'09'x||'min_gain'||'09'x||'min_margin'||'09'x||'max_cost')
  a=.array~of('SPEAR-ROUTE-1',self~minFrames,self~sampleFrames,self~minPhoneFrames,self~minGain,self~minMargin,self~maxCost)
  f~lineout(a~toString('L','09'x))
  f~close
::method load class
  use strict arg path
  a=.SpearFields~readRows(path,'schema'||'09'x||'min_frames'||'09'x||'sample_frames'||'09'x||'min_phone_frames'||'09'x||'min_gain'||'09'x||'min_margin'||'09'x||'max_cost')
  if a[2]~items>0 | a[1]~items\=1 then raise syntax 93.900 array('Invalid routing policy file')
  r=a[1][1]
  if r['schema']\=='SPEAR-ROUTE-1' then raise syntax 93.900 array('Unsupported routing policy')
  return self~new(r['min_frames'],r['sample_frames'],r['min_phone_frames'],r['min_gain'],r['min_margin'],r['max_cost'])

::class SpearProfileRouter public
::method init
  expose pooled experts policy phones lexicon parameters excluded
  use strict arg u, candidates, words, routePolicy
  if \u~isA(.SpearAcousticModel) | \candidates~isA(.directory) | \words~isA(.directory) | \routePolicy~isA(.SpearRoutePolicy) then raise syntax 93.900 array('Invalid router inputs')
  if candidates~items>4096 | words~items=0 then raise syntax 93.900 array('Router inventory envelope exceeded')
  policy=routePolicy~snapshot; pooled=u~snapshot
  lexicon=.directory~new; seen=.directory~new
  do w over words~allIndexes~sort
    a=words[w]
    if \a~isA(.array) then raise syntax 93.900 array('Invalid lexicon phone array')
    if a~items=0 | a~size\=a~items | a~dimension\=1 then raise syntax 93.900 array('Invalid lexicon pronunciation')
    lexicon[w]=a~copy
    do p over a
      if \p~isA(.string) then raise syntax 93.900 array('Invalid phone token')
      seen[p]=1
    end
  end
  phones=seen~allIndexes~sort
  if phones~items=0 | phones~items>256 then raise syntax 93.900 array('Phone inventory outside routing envelope')
  if \self~eligible(pooled) then raise syntax 93.900 array('Pooled control lacks phone/duration coverage')
  experts=.directory~new; parameters=.directory~new; excluded=.array~new
  parameters['@POOLED']=self~parametersFor(pooled)
  do id over candidates~allIndexes~sort
    if id=='@POOLED' | id=='' | strip(id)\==id then raise syntax 93.900 array('Reserved or invalid expert key')
    m=candidates[id]
    if \m~isA(.SpearAcousticModel) then raise syntax 93.900 array('Invalid expert model')
    /* Never compare an expert trained on a narrower inventory to a more
       complete expert. Missing phones/duration mean use pooled instead. */
    if \self~eligible(m) then do
      excluded~append(id)
      iterate
    end
    snap=m~snapshot
    experts[id]=snap
    parameters[id]=self~parametersFor(snap)
  end
::method eligible private
  expose policy phones
  use strict arg m
  do p over phones
    if m~phoneCount(p)<policy~minPhoneFrames then return .false
    d=m~duration(p)
    if d==.nil then return .false
    if d[2]>60 then return .false
  end
  return .true
::method parametersFor private
  expose phones
  use strict arg m
  a=.array~new
  do p over phones; a~append(m~parameters(p)); end
  return a

::method inventory
  expose experts excluded phones
  info=.directory~new
  info['ELIGIBLE']=experts~allIndexes~sort
  info['EXCLUDED']=excluded~copy
  info['PHONES']=phones~copy
  return info
::method route
  expose policy experts parameters
  use strict arg frames
  numeric digits 18
  if \frames~isA(.array) then raise syntax 93.900 array('Expected feature array')
  n=frames~items
  if frames~dimension\=1 | frames~size\=n | n=0 | n>6000 then raise syntax 93.900 array('Feature count outside routing envelope')
  /* Deterministic evenly spread selection, bounded by policy.
     This is a feature-only prefix-independent sample, not test labels. */
  sample=.array~new; count=min(n,policy~sampleFrames)
  do i=1 to count
    if count=1 then j=1
    else j=1+((i-1)*(n-1))%(count-1)
    sample~append(frames[j])
  end
  resultInfo=.directory~new
  resultInfo['PROFILE']='@POOLED'
  resultInfo['FRAMES']=n; resultInfo['SAMPLED']=count
  resultInfo['SCORES']=.directory~new
  resultInfo['BEST']=.nil; resultInfo['MARGIN']=.nil; resultInfo['GAIN']=.nil
  resultInfo['POOLED']=.nil; resultInfo['BEST_COST']=.nil
  if n<policy~minFrames then do
    resultInfo['REASON']='TOO_SHORT'
    return resultInfo
  end
  baseline=SpearProfileCost(sample,parameters['@POOLED'])
  resultInfo['POOLED']=baseline
  if experts~items=0 then do
    resultInfo['REASON']='NO_ELIGIBLE_EXPERT'
    return resultInfo
  end
  best=.nil; second=.nil; chosen=.nil
  scores=resultInfo['SCORES']
  do id over experts~allIndexes~sort
    c=SpearProfileCost(sample,parameters[id])
    scores[id]=c
    if best==.nil then do
      best=c; chosen=id
    end
    else if c<best then do
      second=best; best=c; chosen=id
    end
    else if second==.nil then second=c
    else if c<second then second=c
  end
  gain=baseline-best
  resultInfo['BEST']=chosen; resultInfo['BEST_COST']=best; resultInfo['GAIN']=gain
  if second\==.nil then resultInfo['MARGIN']=second-best
  select
    when best>policy~maxCost then resultInfo['REASON']='OUT_OF_PROFILE'
    when gain<policy~minGain then resultInfo['REASON']='POOLED_PREFERRED'
    when second==.nil then resultInfo['REASON']='NO_RUNNER_UP'
    when second-best<policy~minMargin then resultInfo['REASON']='AMBIGUOUS'
    otherwise do
      resultInfo['PROFILE']=chosen
      resultInfo['REASON']='EXPERT'
    end
  end
  return resultInfo

::method recognize
  expose pooled experts lexicon
  use strict arg frames
  decision=self~route(frames)
  id=decision['PROFILE']
  m=pooled
  if id\=='@POOLED' then m=experts[id]
  out=.SpearWordDecoder~new~decode(frames,m,lexicon)
  answer=.directory~new
  answer['TEXT']=out[1]; answer['COST']=out[2]; answer['ROUTE']=decision
  return answer

/* Standalone selected-model accessor for the existing optional GPU
   emission adapter; returns a snapshot, never the frozen internal object.
   No automatic dispatch. Caller must handle admitted placement separately. */
::method selectedModel
  expose pooled experts
  use strict arg profile
  if profile=='@POOLED' then return pooled~snapshot
  if \experts~hasIndex(profile) then raise syntax 93.900 array('Unknown or ineligible acoustic expert')
  return experts[profile]~snapshot

::requires 'lib/acoustic.cls'
::requires 'spearacoustic' LIBRARY
