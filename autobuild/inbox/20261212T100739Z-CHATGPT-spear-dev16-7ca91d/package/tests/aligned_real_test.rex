/* Real Phonom dev8 and Topic Follower dev7, no private speaker data.
   Architecture Tom Dyer; qualification ChatGPT. */
use strict arg phonomRoot,topicRoot
numeric digits 18
checks=0
model=.TopicModel~load(topicRoot'/data')
base=.SpearFollowerState~new(model)
one=base~observe(.SpearFollowerEvidence~new(model~form('military'),0,1000,'VERIFIED-LEXICAL'))
locked=one
clock=1000
do w over .array~of('commander','army','combat','battle','soldier')
  locked=locked~observe(.SpearFollowerEvidence~new(model~form(w),clock,clock+1000,'VERIFIED-LEXICAL'))
  clock+=1000
end
call check one~session~context('subject')~state\=='LOCKED','one cue cannot lock'
call check locked~session~context('subject')~state=='LOCKED','independent warfare cues lock'
do profile over .array~of(.array~of('model','en-US-CMU','en-US-flap-variants.tsv'),.array~of('model-gb','en-GB-RP','en-GB-glottal-variants.tsv'))
  p=.PhonomPredictor~new(phonomRoot'/'profile[1],phonomRoot'/accents/'profile[3])
  call check p~profileId==profile[2],'actual profile'
  phones=p~wordToPhonemes('two')[1]
  span=.SpearPhoneSpan~new(clock,clock+300,phones~makeArray(' '),.4)
  path=.SpearAlignedPath~new(span,profile[2])
  do history over .array~of('there are','i want')
    expected=p~predict(history,phones,'',5,'COMPLETE')
    answer=path~queryWeighted(p,p~accentProfile,history,'',5)
    call check answer~path==path & answer~acousticDelta=.4,'exact path identity and unconverted delta'
    call check expected~items>0 & answer~candidates~items=expected~items,'real weighted candidate count'
    do i=1 to expected~items
      row=answer~candidates[i]
      call check row['WORD']==expected[i]['WORD'] & row['SCORE']=expected[i]['SCORE'] & row['ACOUSTIC_FACTOR']=1,'unit weight parity'
    end
  end
  denied=path~queryWeighted(p,p~accentProfile,'there are','999999999999',5)
  call check denied~candidates~items=0,'hard T9 exclusion'
  eng=p~wordToPhonemes('engagement')[1]
  span=.SpearPhoneSpan~new(clock,clock+500,eng~makeArray(' '),0)
  ranker=.SpearFollowerPhonom~new(p,.5,1,4)
  control=.SpearFollowerPhonom~new(p,.5,0,4)
  pre=ranker~rank(.SpearFollowerHistory~new(one),.array~of(span))
  call check pre~items>0,'complete acoustic word admitted before lock'
  do row over pre
    call check row~topicBonus=0,'lexical topic influence disabled before lock'
  end
  h=.SpearFollowerHistory~new(locked)
  rows=ranker~rank(h,.array~of(span))
  call check rows~items>0,'locked acoustic recognition'
  call check rows[1]~word=='engagement' & rows[1]~form==model~form('engagement'),'native lexical identity'
  call check rows[1]~concept==model~conceptBySynset('00955670-n'),'canonical warfare sense'
  call check rows[1]~topicBonus>0,'confirmed topic permits lexical influence'
  call check h~extend(rows[1])~state~evidence~items=locked~evidence~items,'unverified recognition does not add evidence'
  do k over .array~of(1,5,32)
    a=p~predict('','','',k,'PREFIX')
    b=control~forecast(h,.array~new,k)
    call check a~items=b~items,'neutral top-K count'
    do i=1 to a~items
      call check a[i]['WORD']==b[i]~word & a[i]['SCORE']=b[i]~phonomScore & b[i]~topicBonus=0,'neutral top-K membership order and score'
    end
  end
  say 'REAL_WEIGHTED_AND_NEUTRAL_PROFILE_PASS' profile[2]
end
say checks 'real provider assertions passed'
exit 0
check:
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
  checks+=1
  return
::requires 'lib/topic_follower.cls'
::requires 'lib/aligned_path.cls'
::requires 'PhonomPredictor.cls'
