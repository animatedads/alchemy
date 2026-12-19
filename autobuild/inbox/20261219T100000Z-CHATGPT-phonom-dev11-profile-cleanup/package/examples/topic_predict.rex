use strict arg topicRoot
m = .TopicModel~load(topicRoot'/data')
p = .PhonomPredictor~new('model-gb')
do context over .array~of('', 'The military commander ordered the army to prepare for combat', 'The couple chose a date for their wedding ceremony and announced their betrothal')
  session = m~session~observe(context)
  f = .PhonomTopicPredictor~new(p,session)
  say 'Context:' context
  do o over f~predict(.nil,'','7464',5)
    say o ' - ' o~concept
  end
  do o over f~predict(.nil,'IH N G EY JH M AX N T','3642436368',5,'COMPLETE','COMPLETE')
    say o ' - ' o~concept
  end
end
::requires 'PhonomTopicPredictor.cls'
