/* Offline native adapter contract, never makes an external call. */
n=0
provider=.TestSecretProvider~new
provider~put('fixture-a','FAKE-ANTHROPIC-ONLY')
provider~put('fixture-o','FAKE-OPENAI-ONLY')
provider~put('bad','BAD'||'0a'x||'HEADER')
broker=.SecretBroker~new(provider)
port=.FixtureApiPort~new
route=.ApiRouteRequirement~new('GB')
factory=.DiplomacyLeaseTransportFactory~new(broker,port,route,'MI.TEST',1024)
a=factory~make('G1','ENG','ALICE','ANTHROPIC','fixture','fixture-a')
o=factory~make('G1','FRA','BOB','OPENAI','fixture','fixture-o')
call eq a~post('HAIKU','{"x":1}',5)[1],'OK'
call eq port~endpoint,'https://api.anthropic.com/v1/messages'
call eq port~family,'HAIKU'
call eq port~routeCountry,'GB'
call eq port~origin,'MI.TEST'
call eq port~timeout,5
call eq port~maxResponse,1024
call eq port~requestId,'G1:ENG:1'
call eq port~headersCleared,.true
call eq broker~activeLeaseCount,0
call eq o~post('SOL','{"x":1}',6)[1],'OK'
call eq port~endpoint,'https://api.openai.com/v1/responses'
call eq port~family,'SOL'
call eq port~requestId,'G1:FRA:1'
call eq port~headersCleared,.true
call eq broker~activeLeaseCount,0
call eq port~calls,2
call eq o~post('HAIKU','{}',5)[1],'ERROR'
call eq o~post('SOL','{}',0)[1],'ERROR'
call eq o~post('SOL','{}',601)[1],'ERROR'
call eq o~post('SOL','{}',5.5)[1],'ERROR'
call eq o~post('SOL','x'~copies(1048577),5)[1],'ERROR'
bad=factory~make('G1','ITA','BOB','OPENAI','fixture','bad')
call eq bad~post('SOL','{}',5)[1],'ERROR'
missing=factory~make('G1','RUS','BOB','OPENAI','fixture','missing')
call eq missing~post('SOL','{}',5)[1],'ERROR'
call eq port~calls,2
call eq broker~activeLeaseCount,0
do mode over .array~of('EXCEPTION','ROUTE','REDIRECT','MISMATCH','OVERFLOW','HTTPERROR')
  port~mode=mode
  result=o~post('SOL','{}',5)
  call eq result[1],'ERROR'
  call eq result[3],''
  call eq broker~activeLeaseCount,0
  call eq port~headersCleared,.true
end
call eq port~calls,8
call eq factory~make('G1','FRA','BOB','OTHER','fixture','fixture-o'),.nil
say 'PASS' n 'MI native API transport contract assertions (offline fixture)'
exit 0
eq:
  use arg actual,expected
  n+=1
  if actual\==expected then do
    say 'FAIL assertion' n
    exit 1
  end
return

::class FixtureApiPort
::attribute endpoint get
::attribute family get
::attribute routeCountry get
::attribute origin get
::attribute timeout get
::attribute maxResponse get
::attribute requestId get
::attribute calls get
::attribute mode
::method init
  expose calls mode
  calls=0; mode='OK'
::method headersCleared
  expose captured
  return captured~items==0
::method execute
  expose endpoint family routeCountry origin timeout maxResponse requestId calls mode captured
  use strict arg request,timeout,maxResponse
  calls+=1
  captured=request~headers
  endpoint=request~url; routeCountry=request~routeRequirement~country; origin=request~originNodeId; requestId=request~id
  if request~method\=='POST' then raise syntax 88.900 array('Expected POST')
  if captured['content-type']\=='application/json' then raise syntax 88.900 array('Expected JSON')
  if endpoint=='https://api.anthropic.com/v1/messages' then do
    family='HAIKU'
    if captured['x-api-key']\=='FAKE-ANTHROPIC-ONLY' | captured['anthropic-version']\=='2023-06-01' | captured~hasIndex('authorization') then raise syntax 88.900 array('Wrong Anthropic headers')
  end
  else do
    family='SOL'
    if captured['authorization']\=='Bearer FAKE-OPENAI-ONLY' | captured~hasIndex('x-api-key') then raise syntax 88.900 array('Wrong OpenAI headers')
  end
  if mode=='EXCEPTION' then raise syntax 88.900 array('Fixture failure')
  if mode=='ROUTE' then return .ApiResponse~new(requestId,0,.nil,'',1,'ROUTE_UNAVAILABLE')
  if mode=='REDIRECT' then return .ApiResponse~new(requestId,200,.nil,'{}',1,'',0,'','','https://other.invalid','HTTP/1.1',1)
  if mode=='MISMATCH' then return .ApiResponse~new('OTHER',200,.nil,'{}',1,'',0,'','',endpoint,'HTTP/1.1',0)
  if mode=='OVERFLOW' then return .ApiResponse~new(requestId,200,.nil,'x'~copies(maxResponse+1),1,'',0,'','',endpoint,'HTTP/1.1',0)
  if mode=='HTTPERROR' then return .ApiResponse~new(requestId,429,.nil,'FAKE-OPENAI-ONLY',1,'',0,'','',endpoint,'HTTP/1.1',0)
  return .ApiResponse~new(requestId,200,.nil,'{}',1,'',0,'','',endpoint,'HTTP/1.1',0)
::requires 'DiplomacyRunnerAdmission.cls'
