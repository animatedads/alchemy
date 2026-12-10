/* SPEAR continuation: exact path handoff, not acoustic calibration.
   Architecture Tom Dyer. Code ChatGPT. */
::class SpearAlignedPath public
::attribute span get
::attribute profileId get
::attribute graphPath get
::method fromGraphWord class
  use strict arg path,index,profileId
  numeric digits 18
  if \datatype(index,'W') then raise syntax 93.900 array('Word index required')
  words=path~words
  if index<1 | index>words~items then raise syntax 93.900 array('Word index out of range')
  target=words[index]
  first=target~wordStartMs; last=target~endMs
  if first==.nil then raise syntax 93.900 array('Word start absent')
  cursor=first; delta=0; selected=.true; eligible=.true
  events=.array~new; phones=.array~new
  do e over path~events
    if e~endMs<=first then iterate
    if e~startMs>=last then leave
    if e~startMs\=cursor | e~endMs>last then raise syntax 93.900 array('Word does not cover complete events')
    if \e~selected & \e~eligible then raise syntax 93.900 array('Ineligible revised event')
    if e\==target then if e~observation\==.nil then raise syntax 93.900 array('Interior word closure')
    events~append(e); phones~append(e~phone)
    cursor=e~endMs; delta+=e~acousticDelta
    selected=selected & e~selected; eligible=eligible & e~eligible
  end
  if cursor\=last | events~items=0 then raise syntax 93.900 array('Incomplete word timeline')
  if events[events~items]\==target then raise syntax 93.900 array('Closure identity mismatch')
  return self~new(.SpearPhoneSpan~new(first,last,phones,delta,eligible,selected),profileId,path,events)
::method init
  expose span profileId graphPath events
  use strict arg span,profileId,graphPath=.nil,eventList=(.array~new)
  events=eventList~copy
  if \span~isA(.SpearPhoneSpan) then raise syntax 93.900 array('Native SPEAR span required')
  if profileId\=='en-US-CMU' & profileId\=='en-GB-RP' then raise syntax 93.900 array('Explicit acoustic inventory required')
  if \span~selected & \span~eligible then raise syntax 93.900 array('Ineligible alternative')
  inventory='AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH'
  if profileId=='en-GB-RP' then inventory=inventory 'AX EA IA IX LO UA'
  do p over span~phones
    if wordpos(p,inventory)=0 then raise syntax 93.900 array('Not a canonical lexical phone')
  end
::method events
  expose events
  return events~copy
::method acousticDelta
  expose span
  return span~acousticDelta
::method unitSlots
  /* Exact whole path only: 1 is neutral, NOT a fitted likelihood.
     Do not combine slots from different paths. */
  expose span
  out=.array~new
  do p over span~phones
    t=.table~new
    t[p]=1
    out~append(t)
  end
  return out
::method query
  /* Legacy canonical control. The caller must bind the exact inventory.
     The result retains the original span; no lexical rescore of acoustics. */
  expose span profileId
  use strict arg predictor,modelProfile,history=.nil,keys='',limit=8
  if modelProfile\==profileId then raise syntax 93.900 array('Acoustic/lexical inventory mismatch')
  if predictor~hasMethod('PROFILEID') then if predictor~profileId\==profileId then raise syntax 93.900 array('Predictor profile mismatch')
  rows=predictor~predict(history,span~phones~toString('L',' '),keys,limit,'COMPLETE','PREFIX')
  return .SpearAlignedPrediction~new(self,rows)
::method queryWeighted
  /* Phonom dev7 exact-slot compatibility route. This deliberately sends
     unit weights and leaves correlated path costs with the acoustic owner. */
  expose span profileId
  use strict arg predictor,accent,history=.nil,keys='',limit=8
  if accent==.nil then raise syntax 93.900 array('Explicit accent profile required')
  if accent~modelProfile\==profileId then raise syntax 93.900 array('Accent/acoustic inventory mismatch')
  if predictor~hasMethod('PROFILEID') then if predictor~profileId\==profileId then raise syntax 93.900 array('Predictor profile mismatch')
  do p over span~phones
    parents=accent~parentCodes(p)
    if parents~items\=1 then raise syntax 93.900 array('Canonical path must not expand')
    if parents[1]\==p then raise syntax 93.900 array('Canonical path must not remap')
  end
  rows=predictor~predictWeightedAllophones(history,self~unitSlots,keys,limit,'COMPLETE','PREFIX',accent)
  return .SpearAlignedPrediction~new(self,rows)

::class SpearAlignedPrediction public
::attribute path get
::method init
  expose path candidates
  use strict arg path,rows
  if \path~isA(.SpearAlignedPath) | \rows~isA(.array) then raise syntax 93.900 array('Path and candidates required')
  candidates=rows~copy
::method candidates
  expose candidates
  return candidates~copy
::method acousticDelta
  expose path
  return path~acousticDelta

::requires 'lib/topic.cls'
