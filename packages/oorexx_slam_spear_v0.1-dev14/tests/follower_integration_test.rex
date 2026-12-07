/* Real released Topic Follower + Phonom, independent artificial acoustic spans. */
parse arg topicRoot phonomRoot
if topicRoot=='' | phonomRoot=='' then exit 2
numeric digits 18
checks=0
model=.TopicModel~load(topicRoot)
p=.PhonomPredictor~new(phonomRoot)
if p~profileId=='en-GB-RP' then do
  eng='IH N G EY JH M AX N T'
  mil='M IH L IH T AX R IX'
  wed='W EH D IH NG'
  protocol='P R OW T AX K LO L'
end
else do
  eng='EH N G EY JH M AH N T'
  mil='M IH L AH T EH R IY'
  wed='W EH D IH NG'
  protocol='P R OW T AH K AA L'
end
base=.SpearFollowerState~new(model)
root=.SpearFollowerHistory~new(base)
ranker=.SpearFollowerPhonom~new(p,.5,1,4)
milSpan=.SpearPhoneSpan~new(0,1000,mil~makeArray(' '),0)
wedSpan=.SpearPhoneSpan~new(0,1000,wed~makeArray(' '),0)
engSpan=.SpearPhoneSpan~new(1000,2000,eng~makeArray(' '),0)
neutral=ranker~rank(.SpearFollowerHistory~new(base~advance(1000)),.array~of(engSpan))
call check neutral[1]~word=='engagement' & neutral[1]~senses~items=2,'native alternatives retained'
call check neutral[1]~concept==.nil & neutral[1]~topicBonus=0,'neutral unresolved concept not guessed'
milOptions=ranker~rank(root,.array~of(milSpan))
wedOptions=ranker~rank(root,.array~of(wedSpan))
call check milOptions[1]~form==model~form('military'),'canonical native lexical identity'
call check milOptions[1]~concept==.nil,'unverified military sense remains unresolved'
call check wedOptions[1]~word=='wedding','Phonom wedding phones mapped'
milGuess=root~extend(milOptions[1])
milConfirmed=root~extend(milOptions[1],.SpearFollowerEvidence~new(milOptions[1]~form,0,1000,'VERIFIED-LEXICAL'))
wedConfirmed=root~extend(wedOptions[1],.SpearFollowerEvidence~new(wedOptions[1]~form,0,1000,'VERIFIED-LEXICAL'))
call check root~state~evidence~items=0 & milGuess~state~evidence~items=0,'speculation does not update state'
call check milConfirmed~state~session~rank('subject')[1]~node==model~nodes['warfare'],'real follower warfare topic'
call check wedConfirmed~state~session~rank('subject')[1]~node==model~nodes['marriage'],'real follower marriage topic'
milChoice=ranker~rank(milConfirmed,.array~of(engSpan))[1]
wedChoice=ranker~rank(wedConfirmed,.array~of(engSpan))[1]
guessChoice=ranker~rank(milGuess,.array~of(engSpan))[1]
call check milChoice~concept==model~concepts['engagement~00955670-n'],'military engagement object'
call check wedChoice~concept==model~concepts['engagement~07242871-n'],'marriage engagement object'
call check milChoice~form==wedChoice~form & milChoice~span==wedChoice~span,'same word and acoustic span'
call check milChoice~senses~items=2 & wedChoice~senses~items=2,'both native sense alternatives retained'
call check guessChoice~concept==.nil,'unverified word cannot determine meaning'
call check milChoice~senses[1]~probability>.8 & wedChoice~senses[1]~probability>.5,'provider sense probability used'
leftBranch=milConfirmed~extend(milChoice)
rightBranch=wedConfirmed~extend(wedChoice)
sentence=leftBranch~sentence
call check sentence~isA(.TopicSentence) & sentence~items=2,'native sentence collection'
call check sentence[1]~isA(.TokenObservation) & sentence[2]~isA(.TokenObservation),'native word objects'
call check sentence[1]~usedAsEvidence & \sentence[2]~usedAsEvidence,'native evidence flag reflects independently verified observation'
o1=sentence[1]; o2=sentence[2]
call check o1 o2=='military engagement','blank concatenation'
call check o1||' '||o2=='military engagement','explicit concatenation'
call check sentence~string=='military engagement','sentence string'
call check o2~concept==model~concepts['engagement~00955670-n'],'export keeps original concept reference'
call check o2~concept~string=='combat engagement','concept string output'
call check sentence~concepts[2]==o2~concept,'concept array is actual objects'
call check rightBranch~sentence~concepts[2]==model~concepts['engagement~07242871-n'],'sibling context independent'
say 'SENTENCE:' o1 o2
do o over sentence
  say o ' - ' o~concept
end
amb=milGuess~extend(guessChoice)~sentence
call check amb~concepts~items=2 & amb~concepts[2]==.nil,'ambiguous word slot not dropped'
copySense=sentence[2]~senses; copySense[1]=.nil
call check leftBranch~sentence[2]~concept==model~concepts['engagement~00955670-n'],'export mutation does not change branch sense snapshot'
sess=milConfirmed~state~session
sess~observe('wedding bride marriage wedding')
call check milConfirmed~state~session~rank('subject')[1]~node==model~nodes['warfare'],'session replay isolates external mutation'
call check milConfirmed~state~advance(121001)~session~status('subject')=='UNKNOWN','expired evidence neutral'
/* Forecasts use native TopicFollower senses, with no commit or evidence. */
fw=ranker~forecast(milConfirmed,subword(eng,1,6)~makeArray(' '))
fm=ranker~forecast(wedConfirmed,subword(eng,1,6)~makeArray(' '))
call check fw[1]~concept==model~concepts['engagement~00955670-n'],'forecast military sense'
call check fm[1]~concept==model~concepts['engagement~07242871-n'],'forecast marriage sense'
call check fw[1]~nextPhone==word(eng,7) & fw[1]~isA(.SpearFollowerForecast),'forecast next phoneme'
call check milConfirmed~state~evidence~items=1,'forecast nonmutation'
/* Topic likelihood is separate from original Phonom score; semantic off
   is ranking control, not a second alternative acoustic decoder. */
protoSpan=.SpearPhoneSpan~new(1000,2000,protocol~makeArray(' '),.2,.true,.false)
choices=ranker~rank(milConfirmed,.array~of(engSpan,protoSpan))
off=.SpearFollowerPhonom~new(p,.5,0,4)~rank(milConfirmed,.array~of(engSpan,protoSpan))
call check choices~items>=2 & choices~items=off~items,'same acoustic candidate pool'
changed=0
do c over choices
  call check abs(c~topicBonus)<=1,'topic gain bounded'
  do d over off
    if d~span==c~span & d~form==c~form then do
      call check d~phonomScore=c~phonomScore & d~phonomCost=c~phonomCost & d~topicBonus=0,'independent acoustic and phonetic control'
      if abs(c~topicBonus)>0 then changed+=1
      leave
    end
  end
end
call check changed>0,'real topic word-likelihood affects ranking'
unknown=.SpearPhoneSpan~new(1000,2000,.array~of('ZH','ZH','ZH'),0)
denied=.SpearPhoneSpan~new(1000,2000,eng~makeArray(' '),4.1,.true,.false)
unk=ranker~rank(milConfirmed,.array~of(unknown,denied))
call check unk~items=1 & unk[1]~span==unknown & unk[1]~concept==.nil,'unknown retained and acoustic cap enforced'
denied=.SpearPhoneSpan~new(1000,2000,eng~makeArray(' '),0,.false,.false)
call check ranker~rank(milConfirmed,.array~of(unknown,denied))~items=1,'seam eligibility preserved'
/* An independently supplied native concept object can establish context
   without being flattened or awarding an invented register. */
direct=base~observe(.SpearFollowerEvidence~new(model~concepts['military-personnel'],0,1000,'EXTERNAL-CONFIRMATION'))
call check direct~session~rank('subject')[1]~node==model~nodes['warfare'],'direct concept identity preserved'
call check direct~session~status('register')=='UNKNOWN','concept alone does not invent genre'
call expectReject 'speculative'
call expectReject 'duplicate'
call expectReject 'foreign'
call expectReject 'forecast'
call expectReject 'misaligned'
say p~profileId':' checks 'released-provider checks passed'
exit 0
expectReject:
  use strict arg case
  signal on syntax name rejected
  select
    when case=='speculative' then x=.SpearFollowerEvidence~new(model~form('military'),0,1000,'PREDICTION')
    when case=='duplicate' then x=milConfirmed~state~observe(milConfirmed~state~evidence[1])
    when case=='foreign' then x=base~observe(.SpearFollowerEvidence~new(.TopicConcept~new('military-personnel'),0,1000,'EXTERNAL-CONFIRMATION'))
    when case=='forecast' then x=milConfirmed~extend(fw[1])
    when case=='misaligned' then x=milConfirmed~extend(milChoice,.SpearFollowerEvidence~new(model~form('military'),1000,2000,'VERIFIED-LEXICAL'))
    otherwise exit 2
  end
  signal off syntax
  say 'FAIL accepted' case; exit 1
rejected:
  signal off syntax
  call check 1,'rejected' case
  return
check:
  use strict arg pass,label
  if \pass then do; say 'FAIL' label; exit 1; end
  checks+=1; say 'PASS' label
  return
::requires 'lib/topic_follower.cls'
::requires 'PhonomPredictor.cls'
