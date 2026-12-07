/* Source model retains British distinctions; SPEAR's current acoustics
   can only consume a documented coarsened view. */
parse arg gbModel usModel
if gbModel=='' | usModel=='' then exit 2
numeric digits 18
checks=0
call check .SpearPhonom~profile(gbModel)=='en-GB-RP','verified GB profile'
call check .SpearPhonom~profile(usModel)=='en-US-CMU','verified US profile retained'
p=.PhonomPredictor~new(gbModel)
call check p~profileId=='en-GB-RP' & p~vocabularySize=15147,'actual British predictor loaded'
call check words(p~phonemeInventory)=45 & wordpos('Q',p~phonemeInventory)=0,'45 canonical British phones; Q not canonical'
call check .SpearPhonom~projectPronunciation('LO AX IX IA EA UA','en-GB-RP')=='AA AH IY IH EH UH','explicit lossy compatibility mapping'
call check .SpearPhonom~projectPronunciation('AA AH IY IH EH UH','en-US-CMU')=='AA AH IY IH EH UH','US mapping is identity'
q=p~predict('i am','B R IH Q IH SH','',5,'COMPLETE')
call check q~items>0 & q[1]['WORD']=='british' & q[1]['PHONES']=='B R IH T IH SH','actual Q alias returns canonical T'
cot=p~predict('a','K LO T','',5,'COMPLETE')
caught=p~predict('he','K AO T','',5,'COMPLETE')
call check cot~items>0 & cot[1]['WORD']=='cot' & caught~items>0 & caught[1]['WORD']=='caught','British cot and caught remain distinct in Phonom'
queries=.array~new; expected=.array~new
cases=.array~of(.array~of('i am','B R IH Q IH SH','COMPLETE'),.array~of('i would','L','PREFIX'),.array~of('a','K LO T','COMPLETE'),.array~of('he','K AO T','COMPLETE'),.array~of('the','T AX M AA T OW','COMPLETE'),.array~of('the','L EH F T EH N AX N T','COMPLETE'),.array~of('he said','','PREFIX'))
do c over cases
  best=p~predict(c[1],c[2],'',5,c[3])
  if best~items=0 then exit 3
  h=c[1]; w1=word(h,words(h)); w2='<s>'
  if words(h)>1 then w2=word(h,words(h)-1)
  do entry over best
    queries~append(.array~of(w2,w1,entry['WORD'])); expected~append(entry['SCORE'])
  end
end
actual=SpearPhonomScores(gbModel,queries)
if actual~items\=expected~items then exit 3
do i=1 to actual~items
  if abs(actual[i]-expected[i])>max(.000001,abs(expected[i])*.00000001) then exit 1
end
say 'PASS' actual~items 'British scores match actual Phonom API'
signal on syntax name badAlias
x=.SpearPhonom~projectPronunciation('Q','en-GB-RP')
say 'FAIL Q silently treated as canonical'; exit 1
badAlias:
signal off syntax
call check 1,'Q cannot be silently introduced into acoustic canonical stream'
say checks 'GB functional checks passed'
exit 0
check:
use arg ok,label
if \ok then do; say 'FAIL' label; exit 1; end
say 'PASS' label; checks+=1
return
::requires 'PhonomPredictor.cls'
::requires 'lib/phonom.cls'
