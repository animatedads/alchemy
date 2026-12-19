p = .PhonomPredictor~new('model')
do probe over .array~of(.array~of('i would','L','','PREFIX','PREFIX'), -
  .array~of('there are','T UW','','COMPLETE','PREFIX'), -
  .array~of('i want','T UW','','COMPLETE','PREFIX'), -
  .array~of('at','','4663','PREFIX','COMPLETE'), -
  .array~of('i feel','','4663','PREFIX','COMPLETE'), -
  .array~of('','K AE|EH T','','COMPLETE','PREFIX'), -
  .array~of('i would','L','5453','PREFIX','COMPLETE'), -
  .array~of('','','','PREFIX','PREFIX'))
  say 'QUERY:' probe[1] '/' probe[2] '/' probe[3]
  do c over p~predict(probe[1],probe[2],probe[3],5,probe[4],probe[5])
    say c['WORD'] c['PHONES'] c['T9'] c['SCORE']
  end
end
::requires 'PhonomPredictor.cls'
