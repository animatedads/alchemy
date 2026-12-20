/* Direct regression for the draft boundary. */
m = .BrandDrafts~new
call check m~save('rf','Rasen Falcon',0), 'SAVED'
call check m~save('rf','Changed',0), 'CONFLICT'
call check m~save('rf','Changed',1), 'SAVED'
r = m~get('rf')
call check r['revision'], 2
r['name'] = 'Detached'
call check m~get('rf')~at('name'), 'Changed'
call check m~save('../bad','Name',0), 'INVALID_ID'
call check m~save('valid','',0), 'INVALID_NAME'
call check m~save('valid','Name','bad'), 'INVALID_REVISION'
call check m~get('missing') == .nil, 1
call check m~publish, 'DENIED'
say 'PASS draft model'
exit 0
check:
  parse arg actual, wanted
  if actual \== wanted then do
    say 'FAIL' actual 'expected' wanted
    exit 1
  end
  return
::requires 'brandmodel.cls'

