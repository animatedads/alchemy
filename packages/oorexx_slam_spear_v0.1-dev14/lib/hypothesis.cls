/* Local hand-off contract. SPEAR does not instantiate a predictor or
   grant it access to audio, models or speaker identity. */
::class SpearHypothesis public
::method header class
  return space('start_ms end_ms evidence_start_ms canonical variant acoustic_cost duration_cost variant_cost event_cost local_cost local_delta local_rank selected fusion_eligible',1,'09'x)
::method rank class
  /* Arc rows from the native routine: one per canonical parent.
     Prediction directory: canonical => bounded support in [0,1].
     Returns [arc, acoustic_delta, bonus, fused_cost]. No path commits
     are made here. Inference policy is owned by the caller. */
  use strict arg candidates, support, weight, cap
  numeric digits 18
  if \candidates~isA(.array) | \support~isA(.directory) then raise syntax 93.900 array('Invalid fusion inputs')
  if candidates~items<1 | candidates~items>40 then raise syntax 93.900 array('Candidate bounds')
  if \datatype(weight,'N') | \datatype(cap,'N') then raise syntax 93.900 array('Invalid fusion policy')
  if weight<0 | weight>100 | cap<0 | cap>100 then raise syntax 93.900 array('Fusion policy bounds')
  if support~items>40 then raise syntax 93.900 array('Prediction inventory bounds')
  do canonical over support~allIndexes
    if wordpos(canonical,'AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH SIL')=0 then raise syntax 93.900 array('Unrecognised prediction symbol')
    x=support[canonical]
    if \datatype(x,'N') then raise syntax 93.900 array('Invalid support')
    if x<0 | x>1 then raise syntax 93.900 array('Support outside [0,1]')
  end
  ranked=.array~new; seen=.directory~new; last=-1; selected=0
  do arc over candidates
    if \arc~isA(.array) then raise syntax 93.900 array('Invalid arc')
    if arc~items\=10 then raise syntax 93.900 array('Invalid arc width')
    canonical=arc[2]
    if wordpos(canonical,'AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH SIL')=0 then raise syntax 93.900 array('Unrecognised arc symbol')
    if seen~hasIndex(canonical) then raise syntax 93.900 array('Duplicate canonical candidate')
    seen[canonical]=1
    delta=arc[8]
    if \datatype(delta,'N') then raise syntax 93.900 array('Invalid acoustic delta')
    if delta<0 | delta>1e12 | delta<last then raise syntax 93.900 array('Unordered acoustic alternatives')
    if ranked~items=0 & delta\=0 then raise syntax 93.900 array('First arc must have zero delta')
    last=delta
    if arc[10]\=0 & arc[10]\=1 then raise syntax 93.900 array('Invalid path indicator')
    selected+=arc[10]
    bonus=0
    if support~hasIndex(canonical) & canonical\=='SIL' then bonus=min(cap,weight*support[canonical])
    item=.array~of(arc,delta,bonus,delta-bonus)
    /* Stable insertion order on acoustic rank ties. */
    at=ranked~items+1
    do j=1 to ranked~items
      if item[4]<ranked[j][4] then do; at=j; leave; end
    end
    ranked~append(item)
    do j=ranked~items to at+1 by -1
      ranked[j]=ranked[j-1]
    end
    ranked[at]=item
  end
  if selected\=1 then raise syntax 93.900 array('Exactly one original path arc required')
  return ranked
