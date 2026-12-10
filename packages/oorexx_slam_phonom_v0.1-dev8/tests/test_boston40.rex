/* Native graph interoperation: Phonom candidate, confirmed observation,
   Boston proposition and supplied concept are the same live object. */
numeric digits 18
topicRoot=value('TOPIC_FOLLOWER_ROOT',,'ENVIRONMENT')
bcRoot=value('BC_ROOT',,'ENVIRONMENT')
compiledRoot=value('BC_COMPILED_ROOT',,'ENVIRONMENT')
p=.PhonomPredictor~new('model-gb')
do scenario over .array~of(.array~of('military commander army combat infantry','warfare','00955670-n','battle'), .array~of('bride wedding groom ceremony marriage','marriage','07242871-n','betrothal'))
  reader=.Reader~new(compiledRoot)
  m=.TopicModel~load(topicRoot'/data',bcRoot,reader~cs)
  s=m~session~observe(scenario[1])
  bridge=.PhonomTopicPredictor~new(p,s)
  call check bridge~topicLock~locked & bridge~topicLock~node~id == scenario[2], 'locked domain'
  expected=reader~cs~concept('oewn:'||scenario[3])
  call check expected~id == scenario[4], 'Boston canonical identity'
  call check m~conceptBySynset(scenario[3]) == expected,'same store concept'
  sentence=.TopicSentence~new
  sentence~source='The engagement lasted two hours.'
  sentence~append(s~observeForm(m~form('the'),'The',1))
  prediction=bridge~predict('the','IH N G EY JH M AX N T','3642436368',5,'COMPLETE','COMPLETE')
  call check prediction~items = 1,'joint input exact'
  o=prediction[1]
  call check o~concept == expected & o~concept~isA(.Concept),'Phonom is actual graph object'
  call check o~senses~items = 2,'unselected sense retained'
  call check o~topicLock~node == m~nodes[scenario[2]],'actual topic node'
  before=s~observed
  accepted=bridge~accept(o,'engagement',5)
  call check s~observed = before+1,'single confirmation'
  call check accepted~concept == expected & accepted~offset = 5 & accepted~length = 10,'confirmed object and offset'
  sentence~append(accepted)
  sentence~append(s~observeForm(m~form('lasted'),'lasted',16))
  sentence~append(s~observeForm(m~form('two'),'two',23))
  sentence~append(s~observeForm(m~form('hours'),'hours',27))
  sentence~append(s~observeSentence(copies(' ',31)'.')[1])
  call check sentence[2]~concept == expected,'sentence native identity'
  call check sentence[6]~offset = 32 & sentence[6]~string == '.','punctuation and offset'
  res=reader~readObservations(sentence)
  call check res['UNREAD']~items = 0 & res['NOTES']~items = 0,'Boston parses object sequence'
  call check res['PROPS']~items = 1,'Boston proposition'
  found=.false
  do id over reader~ents~allIndexes
    if reader~cs~conceptById(reader~ents[id]~concept) == expected then found=.true
  end
  call check found,'Boston entity carries same concept object'
  say 'BOSTON_NATIVE_CASE' scenario[2] o '-' o~concept
end
say 'PHONOM_BOSTON_NATIVE_PASS'
exit 0
check:
  use strict arg ok,msg
  if \ok then do
    say 'FAIL:' msg
    exit 1
  end
  return
::requires 'PhonomTopicPredictor.cls'
::requires 'reader.cls'
