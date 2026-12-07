/* Independently constructed synthetic semantic graph; actual Phonom v0.1-dev2. */
parse arg model
if model=='' then exit 2
numeric digits 18
checks=0
g='qualification-graph-r1'
war=.SpearConcept~new(g,'war','Military conflict','SUBJECT')
marriage=.SpearConcept~new(g,'marriage','Marriage','SUBJECT')
arms=.SpearConcept~new(g,'arms','Armed forces','SUBJECT')
law=.SpearConcept~new(g,'court','Court decision','GENRE')
rfc=.SpearConcept~new(g,'rfc','RFC','GENRE')
mil=.SpearLexicalSense~new(arms,'military-1','military')
wed=.SpearLexicalSense~new(marriage,'wedding-1','wedding')
battle=.SpearLexicalSense~new(war,'battle-1','battle')
combat=.SpearLexicalSense~new(war,'engage-war','engagement')
betrothal=.SpearLexicalSense~new(marriage,'engage-marriage','engagement')
section=.SpearLexicalSense~new(law,'section-legal','section')
protocol=.SpearLexicalSense~new(rfc,'protocol-rfc','protocol')
graph=.SpearTopicGraph~new(g,.array~of(war,marriage,arms,law,rfc), -
  .array~of(.SpearConceptLink~new(arms,war,.8)), -
  .array~of(mil,wed,battle,combat,betrothal,section,protocol))
base=.SpearTopicState~new(graph)
call check base~support(war)=0 & base~support(marriage)=0,'neutral graph'
warState=base~observe(.SpearTopicEvidence~new(mil,0,1000,1,'EXTERNAL-CONFIRMATION'))
marriageState=base~observe(.SpearTopicEvidence~new(wed,0,1000,1,'EXTERNAL-CONFIRMATION'))
call check warState~support(war)>0 & warState~support(marriage)=0,'military activates military conflict via graph edge'
call check marriageState~support(marriage)>0 & marriageState~support(war)=0,'wedding activates independent marriage branch'
call check base~evidence~items=0 & base~support(war)=0,'parent state immutable'
rich=warState~observe(.SpearTopicEvidence~new(battle,1000,2000,1,'EXTERNAL-CONFIRMATION'))
call check rich~support(war)>warState~support(war),'additional distinct evidence reinforces graph region'
dual=rich~observe(.SpearTopicEvidence~new(section,2000,3000,1,'EXTERNAL-CONFIRMATION'))
call check dual~support(war)>0 & dual~support(law)>0,'genre and subject coexist'
mixed=dual~observe(.SpearTopicEvidence~new(wed,3000,4000,1,'EXTERNAL-CONFIRMATION'))
call check mixed~support(war)>0 & mixed~support(marriage)>0,'competing subjects coexist'
call check warState~advance(31000)~support(war)<warState~support(war),'elapsed-time decay'
call check warState~advance(121001)~support(war)=0,'expired evidence neutral'
call check graph~sensesFor('engagement')~items=2,'homograph retains two objects'
senses=graph~sensesFor('engagement'); senses[1]=wed
call check graph~sensesFor('engagement')[1]==combat,'sense array defensive copy'
records=warState~evidence; records[1]=.nil
call check warState~evidence[1]~sense==mil,'evidence array defensive copy'
p=.PhonomPredictor~new(model)
if p~profileId=='en-GB-RP' then do
  pron='IH N G EY JH M AX N T'
  mpron='M IH L IH T AX R IX'
end
else do
  pron='EH N G EY JH M AH N T'
  mpron='M IH L AH T EH R IY'
end
ranker=.SpearTopicPhonom~new(p,.5,1,4)
mspan=.SpearPhoneSpan~new(0,1000,mpron~makeArray(' '),0)
mrank=ranker~rank(.SpearRecognitionHistory~new(base),.array~of(mspan))
call check mrank[1]~word=='military' & mrank[1]~sense==mil,'actual Phonom military returns lexical sense object'
root=.SpearRecognitionHistory~new(base)
guessed=root~extend(mrank[1])
call check guessed~state~support(war)=0,'mere recognition prediction cannot self-confirm'
confirmed=root~extend(mrank[1],.SpearTopicEvidence~new(mil,0,1000,1,'EXTERNAL-CONFIRMATION'))
call check confirmed~state~support(war)>0,'verified branch receives graph evidence'
call check guessed~state~support(war)=0 & root~state~support(war)=0,'sibling and root remain unaffected'
span=.SpearPhoneSpan~new(1000,1500,pron~makeArray(' '),0)
source=span~phones; source[1]='ZH'
call check span~phones[1]==word(pron,1),'phone arrays immutable by defensive copying'
wa=ranker~rank(confirmed,.array~of(span))
ma=ranker~rank(.SpearRecognitionHistory~new(marriageState),.array~of(span))
na=ranker~rank(guessed,.array~of(span))
call check wa[1]~word=='engagement' & wa[1]~sense==combat,'military engagement preferred'
call check ma[1]~word=='engagement' & ma[1]~sense==betrothal,'marriage engagement preferred'
call check wa[1]~span==wa[2]~span & wa[1]~word==wa[2]~word & wa[1]~sense\==wa[2]~sense,'same audio/word, two distinct concepts'
call check wa[1]~predictorScore=wa[2]~predictorScore & wa[1]~phonomCost=wa[2]~phonomCost,'only topic score distinguishes homophonous senses'
call check wa[1]~topicBonus>wa[2]~topicBonus & wa[1]~totalCost<wa[2]~totalCost,'separate bounded score affects ranking'
call check na[1]~topicBonus=0 & na[2]~topicBonus=0,'no prior from self-predicted context'
leftBranch=confirmed~extend(wa[1])
rightBranch=confirmed~extend(wa[2])
call check leftBranch~candidate~sense==combat & rightBranch~candidate~sense==betrothal,'competing histories never merge by spelling'
call check leftBranch~parent==rightBranch~parent & leftBranch~parent==confirmed,'branch objects share immutable ancestor'
call check leftBranch~state~evidence~items=1 & rightBranch~state~evidence~items=1,'semantic rank itself adds no evidence'
call check leftBranch~recentWords[1]~sense==mil & leftBranch~recentWords[2]~sense==combat,'recent context retains object identities'
control=.SpearTopicPhonom~new(p,.5,0,4)
zero=control~rank(confirmed,.array~of(span))
call check zero[1]~topicBonus=0 & zero[2]~topicBonus=0 & zero[1]~totalCost=zero[2]~totalCost,'semantic zero-weight control'
unknown=.SpearPhoneSpan~new(1000,1500,.array~of('ZH','ZH','ZH'),0)
unk=ranker~rank(confirmed,.array~of(unknown))
call check unk~items=1 & unk[1]~word=='<unk>' & unk[1]~span==unknown & unk[1]~topicBonus=0,'unknown audio retained without semantic invention'
alt=.SpearPhoneSpan~new(1000,1500,pron~makeArray(' '),4.1,.true,.false)
denied=ranker~rank(confirmed,.array~of(unknown,alt))
call check denied~items=1 & denied[1]~span==unknown,'acoustic cap rejects unsupported alternative'
alt=.SpearPhoneSpan~new(1000,1500,pron~makeArray(' '),0,.false,.false)
denied=ranker~rank(confirmed,.array~of(unknown,alt))
call check denied~items=1 & denied[1]~span==unknown,'seam-ineligible alternative excluded'
alt=.SpearPhoneSpan~new(1000,1500,pron~makeArray(' '),.1,.true,.false)
allowed=ranker~rank(confirmed,.array~of(unknown,alt))
call check allowed[1]~sense==combat & allowed[1]~span==alt,'bounded semantic ranking selects only supplied path'
prefix=subword(pron,1,6)~makeArray(' ')
fw=ranker~forecast(confirmed,prefix)
fm=ranker~forecast(.SpearRecognitionHistory~new(marriageState),prefix)
call check fw[1]~word=='engagement' & fw[1]~sense==combat,'partial phone forecast predicts military sense'
call check fm[1]~word=='engagement' & fm[1]~sense==betrothal,'partial phone forecast predicts marriage sense'
call check fw[1]~nextPhone==word(pron,7),'forecast offers next expected phoneme'
call check fw[1]~isA(.SpearTopicForecast) & \fw[1]~isA(.SpearTopicCandidate),'forecast has distinct speculative type'
call check confirmed~state~evidence~items=1,'forecasts leave observation state unchanged'
call expectReject 'forecast'
/* Stress retention through >128 independent, successive observations. */
many=base
do i=1 to 140
  many=many~observe(.SpearTopicEvidence~new(mil,(i-1)*10,i*10,.5,'EXTERNAL-CONFIRMATION'))
end
call check many~evidence~items=128 & many~evidence[1]~startMs=120,'bounded evidence history'
/* Fail closed on speculative, duplicate, foreign and mismatched evidence. */
call expectReject 'speculative'
call expectReject 'duplicate'
call expectReject 'foreign'
call expectReject 'mismatch'
call expectReject 'clock'
say p~profileId':' checks 'topic object checks passed'
exit 0
expectReject:
  use strict arg case
  signal on syntax name rejected
  select
    when case=='speculative' then x=.SpearTopicEvidence~new(mil,0,1000,1,'PREDICTION')
    when case=='duplicate' then x=warState~observe(warState~evidence[1])
    when case=='foreign' then do
      fake=.SpearConcept~new(g,'war','Military conflict','SUBJECT')
      x=warState~support(fake)
    end
    when case=='mismatch' then x=confirmed~extend(wa[1],.SpearTopicEvidence~new(betrothal,1000,1500,1,'EXTERNAL-CONFIRMATION'))
    when case=='forecast' then x=confirmed~extend(fw[1])
    when case=='clock' then x=warState~advance(0)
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
::requires 'lib/topic.cls'
::requires 'PhonomPredictor.cls'
