/* Upstream class is loaded and queried unchanged. Compare native score
   with actual prediction entries for contexts and phone prefixes. */
parse arg model
if model=='' then exit 2
numeric digits 18
if \ .SpearPhonom~verifyModel(model) then exit 3
p=.PhonomPredictor~new(model)
if p~vocabularySize\=124101 then exit 3
queries=.array~new; expected=.array~new
cases=.array~of(.array~of('i would','L','','PREFIX'),.array~of('there are','T UW','','COMPLETE'),.array~of('i want','T UW','','COMPLETE'),.array~of('at','','4663','PREFIX'),.array~of('i feel','','4663','PREFIX'),.array~of('','K AE|EH T','','PREFIX'),.array~of('he said','','','PREFIX'),.array~of('gop','','','PREFIX'))
do c over cases
  best=p~predict(c[1],c[2],c[3],5,c[4])
  if best~items=0 then exit 3
  w1='<s>'; w2='<s>'
  h=c[1]
  if words(h)>0 then w1=word(h,words(h))
  if words(h)>1 then w2=word(h,words(h)-1)
  do entry over best
    queries~append(.array~of(w2,w1,entry['WORD'])); expected~append(entry['SCORE'])
  end
end
actual=SpearPhonomScores(model,queries)
if actual~items\=expected~items then exit 3
do i=1 to expected~items
  if abs(actual[i]-expected[i])>max(.000001,abs(expected[i])*.00000001) then do
    say 'FAIL score parity row' i
    exit 1
  end
end
say 'PASS' expected~items 'scores match actual PhonomPredictor API'
say 'PASS upstream vocabulary 124101'
::requires 'PhonomPredictor.cls'
::requires 'lib/phonom.cls'
