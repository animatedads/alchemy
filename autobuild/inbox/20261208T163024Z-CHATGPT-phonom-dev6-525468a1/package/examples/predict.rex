/* Run from package root: rexx examples/predict.rex "model-gb;i would;L;;5;PREFIX;PREFIX" */
parse arg model ";" history ";" phones ";" keys ";" limit ";" phoneMode ";" keyMode
if model = '' then model = 'model-gb'
if limit = '' then limit = 8
if phoneMode = '' then phoneMode = 'PREFIX'
if keyMode = '' then keyMode = 'PREFIX'
p = .PhonomPredictor~new(model)
do candidate over p~predict(history,phones,keys,limit,phoneMode,keyMode)
  say candidate['WORD'] candidate['PHONES'] candidate['T9'] candidate['SCORE']
end
::requires 'PhonomPredictor.cls'
